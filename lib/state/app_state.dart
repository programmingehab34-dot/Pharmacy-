import 'package:flutter/foundation.dart';

import '../data/database_helper.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  AppUser? user;
  List<Product> products = [];
  List<CartItem> cart = [];
  List<Address> addresses = [];
  List<Order> orders = [];
  List<Reminder> reminders = [];
  List<AppNotification> notifications = [];
  List<PaymentCard> cards = [];

  bool loading = true;
  bool busy = false;

  bool get isLoggedIn => user != null;
  bool get isAdmin => user?.isAdmin ?? false;

  int get cartCount => cart.fold(0, (sum, item) => sum + item.quantity);

  double get cartSubtotal =>
      cart.fold(0.0, (sum, item) => sum + item.lineTotal);

  double get deliveryFee {
    if (cart.isEmpty) return 0;
    return cartSubtotal >= 10000 ? 0 : 1000;
  }

  double get cartTotal => cartSubtotal + deliveryFee;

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

  Future<void> init() async {
    try {
      products = await _db.getProducts();
      final savedId = await _db.getSetting('current_user_id');
      if (savedId != null) {
        user = await _db.getUser(int.tryParse(savedId) ?? 0);
      }
      if (user == null) {
        user = await _db.getUserByEmail('demo@alola.com');
        if (user != null) {
          await _db.setSetting('current_user_id', '${user!.id}');
        }
      }
      await _reloadUserData();
    } catch (error) {
      debugPrint('AppState init error: $error');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _reloadUserData() async {
    if (user == null) {
      cart = [];
      addresses = [];
      orders = [];
      reminders = [];
      notifications = [];
      cards = [];
      return;
    }
    final userId = user!.id!;
    cart = await _db.getCart(userId);
    addresses = await _db.getAddresses(userId);
    orders = await _db.getOrders(userId);
    reminders = await _db.getReminders(userId);
    notifications = await _db.getNotifications(userId);
    cards = await _db.getCards(userId);
  }

  Future<void> refreshAll() async {
    products = await _db.getProducts();
    await _reloadUserData();
    notifyListeners();
  }

  Future<void> refreshCart() async {
    if (user == null) return;
    cart = await _db.getCart(user!.id!);
    notifyListeners();
  }

  // --------------------------------------------------------------- auth

  Future<String?> login(String identifier, String password) async {
    if (identifier.trim().isEmpty || password.isEmpty) {
      return 'يرجى إدخال البيانات المطلوبة';
    }
    busy = true;
    notifyListeners();
    try {
      final result = await _db.login(identifier, password);
      if (result == null) {
        return 'بيانات الدخول غير صحيحة';
      }
      user = result;
      await _db.setSetting('current_user_id', '${result.id}');
      await _reloadUserData();
      return null;
    } catch (error) {
      return 'حدث خطأ غير متوقع، حاول مرة أخرى';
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
    if (name.trim().isEmpty ||
        email.trim().isEmpty ||
        phone.trim().isEmpty ||
        password.length < 6) {
      return 'يرجى تعبئة كل الحقول وكلمة مرور من 6 أحرف على الأقل';
    }
    busy = true;
    notifyListeners();
    try {
      if (await _db.userExists(email, phone)) {
        return 'البريد الإلكتروني أو رقم الجوال مستخدم بالفعل';
      }
      final newUser = AppUser(
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        password: password,
      );
      final id = await _db.insertUser(newUser);
      user = newUser.copyWith(id: id);
      await _db.setSetting('current_user_id', '$id');
      await _db.insertNotification(AppNotification(
        userId: id,
        title: 'مرحباً بك في العلا فارما 🎉',
        body: 'تم إنشاء حسابك بنجاح، واستفد من توصيل مجاني عند الطلب بأكثر من 10,000 ر.ي.',
        createdAt: DateTime.now().toIso8601String(),
      ));
      await _reloadUserData();
      return null;
    } catch (error) {
      return 'تعذر إنشاء الحساب، حاول مرة أخرى';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    user = null;
    await _db.removeSetting('current_user_id');
    await _reloadUserData();
    notifyListeners();
  }

  Future<String?> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    if (user == null) return 'يجب تسجيل الدخول أولاً';
    if (name.trim().isEmpty || email.trim().isEmpty || phone.trim().isEmpty) {
      return 'يرجى تعبئة كل الحقول';
    }
    busy = true;
    notifyListeners();
    try {
      final updated =
          user!.copyWith(name: name.trim(), email: email.trim(), phone: phone.trim());
      await _db.updateUser(updated);
      user = updated;
      notifyListeners();
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> resetPassword(String identifier, String newPassword) async {
    return _db.updatePassword(identifier, newPassword);
  }

  // ------------------------------------------------------------- cart

  Future<bool> addToCart(Product product, {int quantity = 1}) async {
    if (user == null) return false;
    if (!product.inStock) return false;
    await _db.addToCart(user!.id!, product.id!, quantity: quantity);
    cart = await _db.getCart(user!.id!);
    notifyListeners();
    return true;
  }

  Future<void> setCartQuantity(CartItem item, int quantity) async {
    await _db.setCartQuantity(item.id, quantity);
    cart = await _db.getCart(user!.id!);
    notifyListeners();
  }

  Future<void> removeCartItem(CartItem item) async {
    await _db.removeCartItem(item.id);
    cart = await _db.getCart(user!.id!);
    notifyListeners();
  }

  Future<void> clearCart() async {
    if (user == null) return;
    await _db.clearCart(user!.id!);
    cart = [];
    notifyListeners();
  }

  // ---------------------------------------------------------- addresses

  Future<void> addAddress(Address address) async {
    await _db.insertAddress(address);
    addresses = await _db.getAddresses(address.userId);
    notifyListeners();
  }

  Future<void> updateAddress(Address address) async {
    await _db.updateAddress(address);
    addresses = await _db.getAddresses(address.userId);
    notifyListeners();
  }

  Future<void> deleteAddress(Address address) async {
    await _db.deleteAddress(address.id!);
    addresses = await _db.getAddresses(address.userId);
    notifyListeners();
  }

  Future<void> setDefaultAddress(Address address) async {
    await _db.setDefaultAddress(address.userId, address.id!);
    addresses = await _db.getAddresses(address.userId);
    notifyListeners();
  }

  // -------------------------------------------------------------- orders

  Future<Order?> placeOrder({
    required Address address,
    required String paymentMethod,
    String notes = '',
  }) async {
    if (user == null || cart.isEmpty) return null;
    busy = true;
    notifyListeners();
    try {
      final subtotal = cartSubtotal;
      final fee = deliveryFee;
      final order = Order(
        userId: user!.id!,
        status: 'pending',
        subtotal: subtotal,
        deliveryFee: fee,
        total: subtotal + fee,
        addressId: address.id,
        addressText: address.fullAddress,
        paymentMethod: paymentMethod,
        notes: notes,
        createdAt: DateTime.now().toIso8601String(),
      );
      final items = cart
          .map((item) => OrderItem(
                productId: item.product.id!,
                name: item.product.name,
                price: item.product.price,
                quantity: item.quantity,
              ))
          .toList();
      final orderId = await _db.createOrder(order, items);
      await _db.clearCart(user!.id!);
      await _db.insertNotification(AppNotification(
        userId: user!.id!,
        title: 'تم استلام طلبك بنجاح ✅',
        body: 'طلبك رقم #$orderId قيد التجهيز، وسنبلغك عند خروجه للتوصيل.',
        createdAt: DateTime.now().toIso8601String(),
      ));
      cart = [];
      orders = await _db.getOrders(user!.id!);
      notifications = await _db.getNotifications(user!.id!);
      products = await _db.getProducts();
      return order.copyWith(id: orderId, items: items);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<Order?> reorder(Order order) async {
    if (user == null) return null;
    for (final item in order.items) {
      await _db.addToCart(user!.id!, item.productId, quantity: item.quantity);
    }
    cart = await _db.getCart(user!.id!);
    notifyListeners();
    return orders.isEmpty ? null : orders.first;
  }

  Future<void> updateOrderStatus(int orderId, String status) async {
    await _db.updateOrderStatus(orderId, status);
    if (user != null) {
      orders = await _db.getOrders(user!.id!);
    }
    notifyListeners();
  }

  Future<List<Order>> fetchAllOrders() => _db.getOrders(0, all: true);

  // ----------------------------------------------------------- reminders

  Future<void> addReminder(Reminder reminder) async {
    await _db.insertReminder(reminder);
    reminders = await _db.getReminders(reminder.userId);
    notifyListeners();
  }

  Future<void> toggleReminder(Reminder reminder, bool active) async {
    await _db.updateReminder(Reminder(
      id: reminder.id,
      userId: reminder.userId,
      medicine: reminder.medicine,
      dosage: reminder.dosage,
      time: reminder.time,
      frequency: reminder.frequency,
      active: active,
      lastTaken: reminder.lastTaken,
    ));
    reminders = await _db.getReminders(reminder.userId);
    notifyListeners();
  }

  Future<void> markReminderTaken(Reminder reminder) async {
    final today = DateTime.now().toIso8601String();
    await _db.updateReminder(Reminder(
      id: reminder.id,
      userId: reminder.userId,
      medicine: reminder.medicine,
      dosage: reminder.dosage,
      time: reminder.time,
      frequency: reminder.frequency,
      active: reminder.active,
      lastTaken: today,
    ));
    reminders = await _db.getReminders(reminder.userId);
    notifyListeners();
  }

  Future<void> deleteReminder(Reminder reminder) async {
    await _db.deleteReminder(reminder.id!);
    reminders = await _db.getReminders(reminder.userId);
    notifyListeners();
  }

  // ------------------------------------------------------- notifications

  Future<void> markNotificationRead(AppNotification item) async {
    await _db.markNotificationRead(item.id!, true);
    notifications = await _db.getNotifications(item.userId);
    notifyListeners();
  }

  Future<void> markAllNotificationsRead() async {
    if (user == null) return;
    await _db.markAllNotificationsRead(user!.id!);
    notifications = await _db.getNotifications(user!.id!);
    notifyListeners();
  }

  // --------------------------------------------------------------- cards

  Future<void> addCard(PaymentCard card) async {
    await _db.insertCard(card);
    cards = await _db.getCards(card.userId);
    notifyListeners();
  }

  Future<void> deleteCard(PaymentCard card) async {
    await _db.deleteCard(card.id!);
    cards = await _db.getCards(card.userId);
    notifyListeners();
  }

  Future<void> setDefaultCard(PaymentCard card) async {
    await _db.setDefaultCard(card.userId, card.id!);
    cards = await _db.getCards(card.userId);
    notifyListeners();
  }

  // --------------------------------------------------------------- admin

  Future<void> updateProductStock(Product product, int stock) async {
    await _db.updateStock(product.id!, stock);
    products = await _db.getProducts();
    notifyListeners();
  }
}
