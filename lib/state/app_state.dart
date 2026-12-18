import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/ids.dart';
import '../core/supabase_config.dart';
import '../data/supabase_repository.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  SupabaseRepository? _repo;

  RealtimeChannel? _liveChannel;
  Timer? _liveRefreshTimer;
  bool _liveOrdersDirty = false;
  bool _liveNotificationsDirty = false;
  bool _liveProductsDirty = false;
  bool liveConnected = false;

  AppUser? user;
  List<Product> products = [];
  List<CartItem> cart = [];
  List<Address> addresses = [];
  List<Order> orders = [];
  List<Reminder> reminders = [];
  List<AppNotification> notifications = [];
  List<PaymentCard> cards = [];
  Set<int> favoriteIds = {};
  StoreSettings settings = const StoreSettings();
  List<String> recentSearches = [];

  SupabaseRepository? get repository => _repo;

  static const _recentSearchesKey = 'recent_searches_v1';
  static const _checkoutTokenKeyPrefix = 'pending_checkout_token_v1_';
  static const _checkoutFingerprintKeyPrefix = 'pending_checkout_fingerprint_v1_';

  bool loading = true;
  bool busy = false;
  String? initError;
  String? lastError;

  bool get isLoggedIn => user != null;
  bool get isAdmin => user?.isAdmin ?? false;

  int get cartCount => cart.fold(0, (sum, item) => sum + item.quantity);

  double get cartSubtotal =>
      cart.fold(0.0, (sum, item) => sum + item.lineTotal);

  double get freeDeliveryThreshold => settings.freeDeliveryThreshold;

  double get deliveryFee {
    if (cart.isEmpty) return 0;
    final threshold = settings.freeDeliveryThreshold;
    if (threshold > 0 && cartSubtotal >= threshold) return 0;
    return settings.deliveryFee;
  }

  double get cartTotal => cartSubtotal + deliveryFee;

  /// وصول واحد وموحّد لكمية المنتج في السلة، حتى تعرض كل الشاشات نفس الرقم.
  CartItem? cartItemFor(Product product) {
    final productId = product.id;
    if (productId == null) return null;
    for (final item in cart) {
      if (item.product.id == productId) return item;
    }
    return null;
  }

  int cartQuantityFor(Product product) {
    return cartItemFor(product)?.quantity ?? 0;
  }

  Address? get defaultAddress {
    if (addresses.isEmpty) return null;
    for (final address in addresses) {
      if (address.isDefault) return address;
    }
    return addresses.first;
  }

  int get unreadNotifications =>
      notifications.where((item) => !item.isRead).length;

  int get activeReminders => reminders.where((item) => item.active).length;

  List<Order> get currentOrders => orders
      .where((order) =>
          order.status != 'delivered' && order.status != 'cancelled')
      .toList();

  List<Order> get pastOrders => orders
      .where((order) =>
          order.status == 'delivered' || order.status == 'cancelled')
      .toList();

  // ----------------------------------------------------- recent searches

  Future<void> _loadRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      recentSearches = prefs.getStringList(_recentSearchesKey) ?? [];
    } catch (error) {
      debugPrint('AppState recent searches load error: $error');
    }
  }

  Future<void> addRecentSearch(String term) async {
    final query = term.trim();
    if (query.isEmpty) return;
    recentSearches = [
      query,
      ...recentSearches.where((item) => item != query),
    ].take(8).toList();
    notifyListeners();
    await _persistRecentSearches();
  }

  Future<void> removeRecentSearch(String term) async {
    recentSearches.removeWhere((item) => item == term);
    notifyListeners();
    await _persistRecentSearches();
  }

  Future<void> clearRecentSearches() async {
    recentSearches = [];
    notifyListeners();
    await _persistRecentSearches();
  }

  Future<void> _persistRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentSearchesKey, recentSearches);
    } catch (error) {
      debugPrint('AppState recent searches save error: $error');
    }
  }

  // ------------------------------------------------------ checkout token

  /// يحافظ على نفس مفتاح إتمام الطلب بعد إغلاق التطبيق أو انقطاع الشبكة.
  /// المفتاح مرتبط بسلة المستخدم حتى لا يُعاد استخدامه لطلب مختلف.
  Future<String> ensureCheckoutToken() async {
    final userId = user?.id;
    if (userId == null) return newClientOrderId();

    final fingerprint = _cartFingerprint();
    final tokenKey = '$_checkoutTokenKeyPrefix$userId';
    final fingerprintKey = '$_checkoutFingerprintKeyPrefix$userId';
    try {
      final prefs = await SharedPreferences.getInstance();
      final existingToken = prefs.getString(tokenKey);
      final existingFingerprint = prefs.getString(fingerprintKey);
      if (existingToken != null &&
          existingToken.trim().isNotEmpty &&
          existingFingerprint == fingerprint) {
        return existingToken;
      }

      final token = newClientOrderId();
      await prefs.setString(tokenKey, token);
      await prefs.setString(fingerprintKey, fingerprint);
      return token;
    } catch (error) {
      debugPrint('AppState checkout token error: $error');
      return newClientOrderId();
    }
  }

  Future<void> clearCheckoutToken() async {
    final userId = user?.id;
    if (userId == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_checkoutTokenKeyPrefix$userId');
      await prefs.remove('$_checkoutFingerprintKeyPrefix$userId');
    } catch (error) {
      debugPrint('AppState checkout token clear error: $error');
    }
  }

  String _cartFingerprint() {
    final parts = cart
        .map((item) => '${item.product.id ?? 0}:${item.quantity}')
        .toList()
      ..sort();
    return parts.join('|');
  }

  // --------------------------------------------------------------- init

  Future<void> init() async {
    loading = true;
    initError = null;
    lastError = null;
    notifyListeners();

    await _loadRecentSearches();

    try {
      if (!SupabaseConfig.isConfigured) {
        initError =
            'الخدمة غير متاحة حالياً. يرجى المحاولة بعد قليل أو التواصل مع الدعم.';
        return;
      }
      if (!SupabaseConfig.initialized) {
        initError = 'تعذر الاتصال بالخدمة. يرجى إعادة تشغيل التطبيق والمحاولة.';
        return;
      }

      _repo = SupabaseRepository(Supabase.instance.client);
      user = await _repo!.restoreSession();
      products = await _repo!.getProducts();
      try {
        settings = await _repo!.getStoreSettings();
      } catch (error) {
        debugPrint('AppState settings error: $error');
      }
      if (user != null) {
        await _reloadUserData();
        await _subscribeLive();
      }
    } catch (error) {
      debugPrint('AppState init error: $error');
      initError = _friendlyError(
        error,
        fallback: 'تعذر الاتصال بالخادم. تحقق من الإنترنت وحاول مرة أخرى.',
      );
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> retry() => init();

  Future<void> _reloadUserData() async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) {
      cart = [];
      addresses = [];
      orders = [];
      reminders = [];
      notifications = [];
      cards = [];
      favoriteIds = {};
      return;
    }

    final userId = current.id!;
    final results = await Future.wait([
      repo.getCart(userId),
      repo.getAddresses(userId),
      repo.getOrders(userId),
      repo.getReminders(userId),
      repo.getNotifications(userId),
      repo.getFavoriteIds(userId),
    ]);

    cart = results[0] as List<CartItem>;
    addresses = results[1] as List<Address>;
    orders = results[2] as List<Order>;
    reminders = results[3] as List<Reminder>;
    notifications = results[4] as List<AppNotification>;
    favoriteIds = results[5] as Set<int>;
    cards = [];
  }

  // ------------------------------------------------------------ realtime

  Future<void> _subscribeLive() async {
    final repo = _repo;
    final current = user;
    await _unsubscribeLive();
    if (repo == null || current == null || current.id == null) return;

    final userId = current.id!;
    final channel = repo.client.channel('customer-live-$userId');
    final userFilter = PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'user_id',
      value: userId,
    );

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          filter: userFilter,
          callback: (_) => _scheduleLiveRefresh(orders: true),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          filter: userFilter,
          callback: (_) => _scheduleLiveRefresh(notifications: true),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'products',
          callback: (_) => _scheduleLiveRefresh(products: true),
        )
        .subscribe((status, error) {
      liveConnected = status == RealtimeSubscribeStatus.subscribed;
      if (error != null) {
        debugPrint('AppState realtime error: $error');
      }
      notifyListeners();
    });

    _liveChannel = channel;
  }

  Future<void> _unsubscribeLive() async {
    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = null;
    _liveOrdersDirty = false;
    _liveNotificationsDirty = false;
    _liveProductsDirty = false;
    liveConnected = false;

    final channel = _liveChannel;
    _liveChannel = null;
    final repo = _repo;
    if (channel != null && repo != null) {
      try {
        await repo.client.removeChannel(channel);
      } catch (error) {
        debugPrint('AppState realtime unsubscribe error: $error');
      }
    }
  }

  void _scheduleLiveRefresh({
    bool orders = false,
    bool notifications = false,
    bool products = false,
  }) {
    _liveOrdersDirty = _liveOrdersDirty || orders;
    _liveNotificationsDirty = _liveNotificationsDirty || notifications;
    _liveProductsDirty = _liveProductsDirty || products;
    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = Timer(
      const Duration(milliseconds: 280),
      () => unawaited(_applyLiveRefresh()),
    );
  }

  Future<void> _applyLiveRefresh() async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) return;

    final wantOrders = _liveOrdersDirty;
    final wantNotifications = _liveNotificationsDirty;
    final wantProducts = _liveProductsDirty;
    _liveOrdersDirty = false;
    _liveNotificationsDirty = false;
    _liveProductsDirty = false;

    try {
      if (wantOrders) {
        orders = await repo.getOrders(current.id!);
      }
      if (wantNotifications) {
        notifications = await repo.getNotifications(current.id!);
      }
      if (wantProducts) {
        products = await repo.getProducts();
      }
      notifyListeners();
    } catch (error) {
      debugPrint('AppState realtime refresh error: $error');
    }
  }

  Future<void> refreshAll() async {
    final repo = _repo;
    if (repo == null) return;
    try {
      products = await repo.getProducts();
      try {
        settings = await repo.getStoreSettings();
      } catch (error) {
        debugPrint('AppState settings refresh error: $error');
      }
      if (user != null) await _reloadUserData();
      lastError = null;
    } catch (error) {
      lastError = _friendlyError(error);
    }
    notifyListeners();
  }

  Future<bool> refreshCart() async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) return false;
    try {
      cart = await repo.getCart(current.id!);
      lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> refreshOrders() async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) return false;
    try {
      orders = await repo.getOrders(current.id!);
      lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  // --------------------------------------------------------------- auth

  Future<String?> login(String identifier, String password) async {
    final repo = _repo;
    final email = identifier.trim();
    if (email.isEmpty || password.isEmpty) {
      return 'يرجى إدخال البريد الإلكتروني وكلمة المرور';
    }
    if (!email.contains('@')) {
      return 'يرجى إدخال بريد إلكتروني صالح';
    }
    if (repo == null) return 'تعذر الاتصال بالخادم، حاول مرة أخرى';

    busy = true;
    notifyListeners();
    try {
      user = await repo.signIn(email, password);
      if (user == null) return 'تعذر تسجيل الدخول، حاول مرة أخرى';
      await _reloadUserData();
      await _subscribeLive();
      return null;
    } catch (error) {
      try {
        await repo.signOut();
      } catch (_) {}
      user = null;
      return _friendlyError(error, fallback: 'تعذر تسجيل الدخول، حاول مرة أخرى');
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final repo = _repo;
    final cleanName = name.trim();
    final cleanEmail = email.trim();
    final cleanPhone = phone.trim();

    if (cleanName.isEmpty ||
        cleanEmail.isEmpty ||
        cleanPhone.isEmpty ||
        password.length < 6) {
      return 'يرجى تعبئة كل الحقول وكلمة مرور من 6 أحرف على الأقل';
    }
    if (!cleanEmail.contains('@')) return 'البريد الإلكتروني غير صالح';
    if (repo == null) return 'تعذر الاتصال بالخادم، حاول مرة أخرى';

    busy = true;
    notifyListeners();
    try {
      user = await repo.signUp(
        name: cleanName,
        email: cleanEmail,
        phone: cleanPhone,
        password: password,
      );
      if (user == null) {
        return 'تم إنشاء الحساب. يرجى تأكيد بريدك الإلكتروني ثم تسجيل الدخول.';
      }
      await _reloadUserData();
      await _subscribeLive();
      return null;
    } catch (error) {
      if (user != null) {
        try {
          await repo.signOut();
        } catch (_) {}
        user = null;
      }
      return _friendlyError(error, fallback: 'تعذر إنشاء الحساب، حاول مرة أخرى');
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _unsubscribeLive();
    try {
      await _repo?.signOut();
    } catch (error) {
      debugPrint('signOut error: $error');
    }
    user = null;
    await _reloadUserData();
    notifyListeners();
  }

  Future<String?> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null) return 'يجب تسجيل الدخول أولاً';
    if (name.trim().isEmpty || phone.trim().isEmpty) {
      return 'يرجى تعبئة الاسم ورقم الجوال';
    }

    busy = true;
    notifyListeners();
    try {
      await repo.updateProfile(name: name.trim(), phone: phone.trim());
      user = current.copyWith(name: name.trim(), phone: phone.trim());
      return null;
    } catch (error) {
      return _friendlyError(error, fallback: 'تعذر حفظ التعديلات');
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> changePassword(String newPassword) async {
    final repo = _repo;
    if (repo == null || user == null) return 'يجب تسجيل الدخول أولاً';
    if (newPassword.length < 6) {
      return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
    }
    try {
      await repo.changePassword(newPassword);
      return null;
    } catch (error) {
      return _friendlyError(error, fallback: 'تعذر تغيير كلمة المرور');
    }
  }

  /// للتوافق مع شاشة قديمة؛ تعمل فقط للمستخدم المسجل دخوله.
  Future<bool> resetPassword(String identifier, String newPassword) async {
    return await changePassword(newPassword) == null;
  }

  // ---------------------------------------------------------------- cart

  Future<bool> addToCart(Product product, {int quantity = 1}) async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) {
      lastError = 'يجب تسجيل الدخول أولاً';
      notifyListeners();
      return false;
    }
    if (!product.inStock || product.id == null) {
      lastError = 'هذا المنتج غير متوفر حالياً';
      notifyListeners();
      return false;
    }

    final addQuantity = math.max(1, quantity);
    final existing = cartItemFor(product);
    if (existing != null &&
        product.stock > 0 &&
        existing.quantity >= product.stock) {
      lastError = 'الكمية المتاحة من هذا المنتج هي ${product.stock} فقط';
      notifyListeners();
      return false;
    }

    // حدّث الواجهة فوراً عند زيادة كمية موجودة، ثم طابقها مع الخادم.
    final previousCart = List<CartItem>.of(cart);
    if (existing != null) {
      final index = cart.indexWhere((item) => item.id == existing.id);
      if (index >= 0) {
        final target = product.stock > 0
            ? math.min(existing.quantity + addQuantity, product.stock)
            : existing.quantity + addQuantity;
        cart = List<CartItem>.of(cart);
        cart[index] = existing.copyWith(quantity: target);
        lastError = null;
        notifyListeners();
      }
    }

    try {
      await repo.addToCart(current.id!, product.id!, quantity: addQuantity);
      cart = await repo.getCart(current.id!);
      lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      cart = previousCart;
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> setCartQuantity(CartItem item, int quantity) async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) {
      lastError = 'يجب تسجيل الدخول أولاً';
      notifyListeners();
      return false;
    }

    final index = cart.indexWhere((entry) => entry.id == item.id);
    if (index < 0) return false;

    final stock = item.product.stock;
    final target = quantity <= 0
        ? 0
        : (stock > 0 ? math.min(quantity, stock) : quantity);
    if (target == item.quantity) return true;

    // تبقى السلة هي المصدر الوحيد، لكن التغيير يظهر قبل انتهاء الشبكة.
    final previousCart = List<CartItem>.of(cart);
    cart = List<CartItem>.of(cart);
    if (target <= 0) {
      cart.removeAt(index);
    } else {
      cart[index] = item.copyWith(quantity: target);
    }
    lastError = null;
    notifyListeners();

    try {
      await repo.setCartQuantity(item.id, target);
      cart = await repo.getCart(current.id!);
      lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      cart = previousCart;
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeCartItem(CartItem item) async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) {
      lastError = 'يجب تسجيل الدخول أولاً';
      notifyListeners();
      return false;
    }

    final previousCart = List<CartItem>.of(cart);
    cart = cart.where((entry) => entry.id != item.id).toList();
    lastError = null;
    notifyListeners();

    try {
      await repo.removeCartItem(item.id);
      cart = await repo.getCart(current.id!);
      lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      cart = previousCart;
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> clearCart() async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) {
      lastError = 'يجب تسجيل الدخول أولاً';
      notifyListeners();
      return false;
    }

    final previousCart = List<CartItem>.of(cart);
    cart = [];
    lastError = null;
    notifyListeners();

    try {
      await repo.clearCart(current.id!);
      lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      cart = previousCart;
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  // ----------------------------------------------------------- addresses

  Future<bool> addAddress(Address address) async {
    final repo = _repo;
    if (repo == null) return false;
    try {
      await repo.insertAddress(address);
      addresses = await repo.getAddresses(address.userId);
      notifyListeners();
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateAddress(Address address) async {
    final repo = _repo;
    if (repo == null) return false;
    try {
      await repo.updateAddress(address);
      addresses = await repo.getAddresses(address.userId);
      notifyListeners();
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteAddress(Address address) async {
    final repo = _repo;
    if (repo == null || address.id == null) return;
    try {
      await repo.deleteAddress(address.id!);
      addresses = await repo.getAddresses(address.userId);
      notifyListeners();
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
    }
  }

  Future<void> setDefaultAddress(Address address) async {
    final repo = _repo;
    if (repo == null || address.id == null) return;
    try {
      await repo.setDefaultAddress(address.id!);
      addresses = await repo.getAddresses(address.userId);
      notifyListeners();
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
    }
  }

  // -------------------------------------------------------------- orders

  Future<Order?> placeOrder({
    required Address address,
    required String paymentMethod,
    String notes = '',
    String? clientOrderId,
  }) async {
    final repo = _repo;
    final current = user;
    if (repo == null ||
        current == null ||
        current.id == null ||
        cart.isEmpty ||
        address.id == null) {
      return null;
    }

    busy = true;
    notifyListeners();
    try {
      // الدفع الإلكتروني معطّل حالياً؛ الدفع عند الاستلام فقط.
      final order = await repo.checkout(
        addressId: address.id!,
        paymentMethod: 'cash',
        notes: notes,
        clientOrderId: clientOrderId,
      );

      // لم يعد هناك داعٍ لإعادة استخدام المفتاح بعد نجاح الطلب.
      await clearCheckoutToken();

      // الطلب أُنشئ بنجاح. أي فشل في تحديث القوائم المحلية بعد ذلك
      // يجب ألا يوهم العميل بأن الطلب لم يُنشأ.
      try {
        cart = await repo.getCart(current.id!);
        orders = await repo.getOrders(current.id!);
        notifications = await repo.getNotifications(current.id!);
        products = await repo.getProducts();
      } catch (refreshError) {
        debugPrint('Post-checkout refresh error: $refreshError');
      }

      lastError = null;
      return order;
    } catch (error) {
      lastError = _friendlyError(error);
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<Order?> fetchOrder(int orderId) async {
    final repo = _repo;
    if (repo == null) return null;
    try {
      final order = await repo.getOrder(orderId);
      if (order != null) {
        final index = orders.indexWhere((item) => item.id == orderId);
        if (index >= 0) {
          orders[index] = order;
        } else {
          orders = [order, ...orders];
        }
        notifyListeners();
      }
      return order;
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
      return null;
    }
  }

  Future<Order?> reorder(Order order) async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) return null;

    try {
      for (final item in order.items) {
        try {
          await repo.addToCart(current.id!, item.productId,
              quantity: item.quantity);
        } catch (_) {
          // تجاهل المنتج غير المتوفر وأكمل الباقي.
        }
      }
      cart = await repo.getCart(current.id!);
      notifyListeners();
      return orders.isEmpty ? null : orders.first;
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateOrderStatus(int orderId, String status) async {
    final repo = _repo;
    if (repo == null) return false;
    try {
      await repo.updateOrderStatus(orderId, status);
      if (user != null) orders = await repo.getOrders(user!.id!);
      notifyListeners();
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<List<Order>> fetchAllOrders() async {
    final repo = _repo;
    if (repo == null) return [];
    try {
      return await repo.getOrders(0, all: true);
    } catch (error) {
      lastError = _friendlyError(error);
      return [];
    }
  }

  // ----------------------------------------------------------- reminders

  Future<bool> addReminder(Reminder reminder) async {
    final repo = _repo;
    if (repo == null) return false;
    try {
      await repo.insertReminder(reminder);
      reminders = await repo.getReminders(reminder.userId);
      notifyListeners();
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleReminder(Reminder reminder, bool active) async {
    final repo = _repo;
    if (repo == null) return false;
    try {
      await repo.updateReminder(Reminder(
        id: reminder.id,
        userId: reminder.userId,
        medicine: reminder.medicine,
        dosage: reminder.dosage,
        time: reminder.time,
        frequency: reminder.frequency,
        active: active,
        lastTaken: reminder.lastTaken,
      ));
      reminders = await repo.getReminders(reminder.userId);
      notifyListeners();
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> markReminderTaken(Reminder reminder) async {
    final repo = _repo;
    if (repo == null) return false;
    try {
      await repo.updateReminder(Reminder(
        id: reminder.id,
        userId: reminder.userId,
        medicine: reminder.medicine,
        dosage: reminder.dosage,
        time: reminder.time,
        frequency: reminder.frequency,
        active: reminder.active,
        lastTaken: DateTime.now().toIso8601String(),
      ));
      reminders = await repo.getReminders(reminder.userId);
      notifyListeners();
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteReminder(Reminder reminder) async {
    final repo = _repo;
    if (repo == null || reminder.id == null) return;
    try {
      await repo.deleteReminder(reminder.id!);
      reminders = await repo.getReminders(reminder.userId);
      notifyListeners();
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
    }
  }

  // ------------------------------------------------------- notifications

  Future<void> markNotificationRead(AppNotification item) async {
    final repo = _repo;
    if (repo == null || item.id == null) return;
    try {
      await repo.markNotificationRead(item.id!, true);
      notifications = await repo.getNotifications(item.userId);
      notifyListeners();
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
    }
  }

  Future<void> markAllNotificationsRead() async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) return;
    try {
      await repo.markAllNotificationsRead(current.id!);
      notifications = await repo.getNotifications(current.id!);
      notifyListeners();
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
    }
  }

  // --------------------------------------------------------------- cards

  Future<void> addCard(PaymentCard card) async {
    final repo = _repo;
    if (repo == null) return;
    try {
      await repo.insertCard(card);
      cards = await repo.getCards(card.userId);
      notifyListeners();
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
    }
  }

  Future<void> deleteCard(PaymentCard card) async {
    final repo = _repo;
    if (repo == null || card.id == null) return;
    try {
      await repo.deleteCard(card.id!);
      cards = await repo.getCards(card.userId);
      notifyListeners();
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
    }
  }

  Future<void> setDefaultCard(PaymentCard card) async {
    final repo = _repo;
    if (repo == null || card.id == null) return;
    try {
      await repo.setDefaultCard(card.id!);
      cards = await repo.getCards(card.userId);
      notifyListeners();
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
    }
  }

  // ------------------------------------------------------------- favorites

  bool isFavorite(Product product) =>
      product.id != null && favoriteIds.contains(product.id);

  Future<void> toggleFavorite(Product product) async {
    final repo = _repo;
    final current = user;
    if (repo == null ||
        current == null ||
        current.id == null ||
        product.id == null) {
      return;
    }
    final productId = product.id!;
    final next = !favoriteIds.contains(productId);
    try {
      await repo.toggleFavorite(current.id!, productId, next);
      if (next) {
        favoriteIds.add(productId);
      } else {
        favoriteIds.remove(productId);
      }
      notifyListeners();
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
    }
  }

  // ----------------------------------------------------------- admin

  Future<bool> updateProductStock(Product product, int stock) async {
    final repo = _repo;
    if (repo == null || product.id == null) return false;
    try {
      await repo.updateStock(product.id!, stock);
      products = await repo.getProducts();
      notifyListeners();
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  // ---------------------------------------------------- prescriptions

  Future<int?> submitPrescription({
    required String notes,
    Uint8List? imageBytes,
    String? fileName,
    String? imagePath,
    String? imageUrl,
  }) async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) return null;
    try {
      return await repo.submitPrescription(
        userId: current.id!,
        notes: notes,
        imageBytes: imageBytes,
        fileName: fileName,
        imagePath: imagePath,
        imageUrl: imageUrl,
      );
    } catch (error) {
      lastError = _friendlyError(error);
      return null;
    }
  }

  // --------------------------------------------------------------- support

  Future<bool> submitSupportTicket({
    required String subject,
    required String message,
  }) async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) return false;
    try {
      await repo.submitSupportTicket(
        userId: current.id!,
        subject: subject,
        message: message,
      );
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      return false;
    }
  }

  // -------------------------------------------------------- consultations

  Future<int?> createConsultation({
    required String topic,
    required String notes,
    String? scheduledAt,
  }) async {
    final repo = _repo;
    final current = user;
    if (repo == null || current == null || current.id == null) return null;
    try {
      return await repo.createConsultation(
        userId: current.id!,
        topic: topic,
        notes: notes,
        scheduledAt: scheduledAt,
      );
    } catch (error) {
      lastError = _friendlyError(error);
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getConsultations() async {
    final repo = _repo;
    if (repo == null) return [];
    lastError = null;
    try {
      return await repo.getConsultations();
    } catch (error) {
      lastError = _friendlyError(error);
      return [];
    }
  }

  Future<bool> updateConsultationStatus(int id, String status) async {
    final repo = _repo;
    if (repo == null) return false;
    try {
      await repo.updateConsultationStatus(id, status);
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getConsultationMessages(
    int consultationId, {
    DateTime? before,
    int limit = 200,
  }) async {
    final repo = _repo;
    if (repo == null) return [];
    try {
      return await repo.getConsultationMessages(
        consultationId,
        before: before,
        limit: limit,
      );
    } catch (error) {
      lastError = _friendlyError(error);
      return [];
    }
  }

  Future<bool> sendConsultationMessage({
    required int consultationId,
    required String body,
    bool asPharmacist = false,
    String? clientId,
  }) async {
    final repo = _repo;
    if (repo == null) return false;
    try {
      await repo.sendConsultationMessage(
        consultationId: consultationId,
        body: body,
        pharmacist: asPharmacist && isAdmin,
        clientId: clientId,
      );
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      return false;
    }
  }

  // ----------------------------------------------------------- chat

  Future<int?> createChatConversation() {
    return createConsultation(
      topic: 'محادثة صيدلانية',
      notes: '',
    );
  }

  Future<List<Map<String, dynamic>>> getChatConversations() =>
      getConsultations();

  Future<List<Map<String, dynamic>>> getChatMessages(
    int consultationId, {
    DateTime? before,
    int limit = 200,
  }) =>
      getConsultationMessages(
        consultationId,
        before: before,
        limit: limit,
      );

  Future<bool> sendChatMessage({
    required int consultationId,
    required String body,
    bool asPharmacist = false,
    String? clientId,
  }) {
    return sendConsultationMessage(
      consultationId: consultationId,
      body: body,
      asPharmacist: asPharmacist,
      clientId: clientId,
    );
  }

  Future<bool> sendChatMedia({
    required int consultationId,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String kind,
    bool asPharmacist = false,
    int? durationMs,
    int? width,
    int? height,
  }) async {
    final repo = _repo;
    if (repo == null) return false;
    try {
      await repo.sendChatMedia(
        consultationId: consultationId,
        bytes: bytes,
        fileName: fileName,
        mimeType: mimeType,
        kind: kind,
        pharmacist: asPharmacist && isAdmin,
        durationMs: durationMs,
        width: width,
        height: height,
      );
      return true;
    } catch (error) {
      lastError = _friendlyError(error);
      return false;
    }
  }

  Future<String?> createChatMediaUrl(String path) async {
    final repo = _repo;
    if (repo == null) return null;
    try {
      return await repo.createChatMediaUrl(path);
    } catch (error) {
      debugPrint('AppState chat media URL error: $error');
      return null;
    }
  }

  Future<bool> markChatRead(
    int consultationId, {
    required bool asPharmacist,
  }) async {
    final repo = _repo;
    if (repo == null) return false;
    try {
      await repo.markConsultationRead(
        consultationId,
        asPharmacist: asPharmacist && isAdmin,
      );
      return true;
    } catch (error) {
      debugPrint('AppState mark chat read error: $error');
      return false;
    }
  }

  // ------------------------------------------------------------- errors

  String _friendlyError(Object error, {String fallback = 'حدث خطأ غير متوقع، حاول مرة أخرى'}) {
    if (error is AuthException) {
      final message = error.message.toLowerCase();
      if (message.contains('invalid login credentials')) {
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة';
      }
      if (message.contains('email not confirmed')) {
        return 'يرجى تأكيد بريدك الإلكتروني أولاً ثم تسجيل الدخول';
      }
      if (message.contains('user already registered')) {
        return 'هذا البريد الإلكتروني مسجل بالفعل';
      }
      if (message.contains('password')) {
        return 'كلمة المرور غير صالحة، استخدم 6 أحرف على الأقل';
      }
      if (message.contains('rate limit')) {
        return 'تمت محاولات كثيرة، حاول بعد قليل';
      }
      return 'تعذر إكمال العملية: ${error.message}';
    }

    if (error is PostgrestException) {
      final message = error.message;
      final detail = '${error.details ?? ''} ${error.hint ?? ''}';
      if (message.contains('OUT_OF_STOCK:')) {
        final name = message.split(':').last;
        return 'الكمية المطلوبة من "$name" غير متوفرة';
      }
      // منع الإلغاء بعد تأكيد الصيدلية (RPC set_order_status).
      if (message.contains('ORDER_ALREADY_CONFIRMED') ||
          detail.contains('ORDER_ALREADY_CONFIRMED')) {
        return 'تم تأكيد طلبك من قبل الصيدلية، لذلك لا يمكن إلغاؤه الآن. '
            'يرجى التواصل مع الصيدلية للمساعدة.';
      }
      if (message.contains('ORDER_ALREADY_CANCELLED') ||
          detail.contains('ORDER_ALREADY_CANCELLED')) {
        return 'تم إلغاء هذا الطلب مسبقاً.';
      }
      switch (message) {
        case 'EMPTY_CART':
          return 'سلتك فارغة';
        case 'INVALID_ADDRESS':
          return 'عنوان التوصيل غير صالح';
        case 'AUTH_REQUIRED':
          return 'يجب تسجيل الدخول أولاً';
        case 'FORBIDDEN':
          return 'ليس لديك صلاحية لهذا الإجراء';
        case 'ORDER_NOT_FOUND':
          return 'الطلب غير موجود';
        case 'OUT_OF_STOCK':
          return 'هذا المنتج غير متوفر حالياً';
        case 'PRODUCT_NOT_FOUND':
          return 'المنتج غير موجود أو غير متاح';
        case 'INVALID_QUANTITY':
          return 'الكمية غير صالحة';
        case 'ADDRESS_NOT_FOUND':
          return 'العنوان غير موجود';
      }
      if (error.code == '42501') {
        return 'ليس لديك صلاحية لهذا الإجراء';
      }
      return fallback;
    }

    return fallback;
  }

  @override
  void dispose() {
    unawaited(_unsubscribeLive());
    super.dispose();
  }
}
