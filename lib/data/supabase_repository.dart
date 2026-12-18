import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

int _asInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

String _asString(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

Map<String, dynamic> _map(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return <String, dynamic>{};
}

/// كل التعامل مع Supabase في مكان واحد.
/// التطبيق يستخدم profile.id (bigint) كما هو مستخدم في النماذج الحالية.
class SupabaseRepository {
  SupabaseRepository(this.client);

  final SupabaseClient client;

  String? get _authId => client.auth.currentUser?.id;

  // ------------------------------------------------------------- auth

  Future<AppUser?> restoreSession() async {
    if (client.auth.currentSession == null) return null;
    return _currentProfile();
  }

  Future<AppUser?> signIn(String email, String password) async {
    await client.auth.signInWithPassword(email: email, password: password);
    return _currentProfile();
  }

  /// يعيد null إذا كان الحساب يحتاج تأكيد البريد الإلكتروني.
  Future<AppUser?> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final response = await client.auth.signUp(
      email: email,
      password: password,
      data: {'name': name, 'phone': phone},
    );
    if (response.session == null) return null;
    return _currentProfile();
  }

  Future<AppUser?> _currentProfile() async {
    final authUser = client.auth.currentUser;
    if (authUser == null) return null;

    final rows = await client
        .from('profiles')
        .select()
        .eq('auth_id', authUser.id)
        .limit(1);

    if (rows.isNotEmpty) return AppUser.fromMap(rows.first);

    // احتياط في حال لم يعمل trigger إنشاء الملف الشخصي.
    final meta = authUser.userMetadata ?? const <String, dynamic>{};
    final inserted = await client
        .from('profiles')
        .insert({
          'auth_id': authUser.id,
          'name': _asString(meta['name']),
          'email': authUser.email ?? '',
          'phone': _asString(meta['phone']),
        })
        .select()
        .single();
    return AppUser.fromMap(inserted);
  }

  Future<void> signOut() => client.auth.signOut();

  Future<void> updateProfile({required String name, required String phone}) async {
    final authId = _authId;
    if (authId == null) throw StateError('AUTH_REQUIRED');
    await client
        .from('profiles')
        .update({'name': name, 'phone': phone})
        .eq('auth_id', authId);
  }

  Future<void> changePassword(String password) async {
    await client.auth.updateUser(UserAttributes(password: password));
  }

  // ---------------------------------------------------------- products

  /// إعدادات المتجر العامة (رسوم التوصيل، حد التوصيل المجاني، بيانات الصيدلية).
  Future<StoreSettings> getStoreSettings() async {
    final rows = await client.from('app_settings').select();
    return StoreSettings.fromRows(rows.map((row) => _map(row)).toList());
  }

  Future<List<Product>> getProducts({String? category, String? query}) async {
    var builder = client.from('products').select().eq('active', true);
    if (category != null && category.isNotEmpty && category != 'الكل') {
      builder = builder.eq('category', category);
    }
    final text = (query ?? '').trim();
    if (text.isNotEmpty) {
      final safe = text
          .replaceAll(',', ' ')
          .replaceAll('%', ' ')
          .replaceAll('(', ' ')
          .replaceAll(')', ' ');
      builder = builder.or('name.ilike.%$safe%,description.ilike.%$safe%');
    }
    final rows = await builder.order('id');
    return rows.map((row) => Product.fromMap(row)).toList();
  }

  Future<Product?> getProduct(int id) async {
    final row = await client
        .from('products')
        .select()
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Product.fromMap(row);
  }

  // -------------------------------------------------- marketplace tenancy

  int? _selectedPharmacyId;

  /// Pharmacy selected for the current customer session. This is UI state
  /// only; Supabase RLS and the checkout RPC remain the final authority.
  int? get selectedPharmacyId => _selectedPharmacyId;

  void selectPharmacy(int pharmacyId) {
    _selectedPharmacyId = pharmacyId;
  }

  void clearSelectedPharmacy() {
    _selectedPharmacyId = null;
  }

  String _safeSearch(String text) => text
      .replaceAll(',', ' ')
      .replaceAll('%', ' ')
      .replaceAll('(', ' ')
      .replaceAll(')', ' ');

  /// Publicly discoverable, approved tenants.
  Future<List<PharmacyListing>> getApprovedPharmacies({
    String? query,
    int? cityId,
    int? districtId,
  }) async {
    var builder = client.from('pharmacies').select().eq('status', 'approved');
    if (cityId != null) builder = builder.eq('city_id', cityId);
    if (districtId != null) builder = builder.eq('district_id', districtId);

    final text = (query ?? '').trim();
    if (text.isNotEmpty) {
      final safe = _safeSearch(text);
      builder = builder.or(
        'name.ilike.%$safe%,description.ilike.%$safe%,address_text.ilike.%$safe%',
      );
    }

    final rows = await builder.order('name');
    return rows
        .map((row) => PharmacyListing.fromMap(_map(row)))
        .toList();
  }

  Future<PharmacyListing?> getPharmacy(int pharmacyId) async {
    final row = await client
        .from('pharmacies')
        .select()
        .eq('id', pharmacyId)
        .eq('status', 'approved')
        .maybeSingle();
    return row == null ? null : PharmacyListing.fromMap(_map(row));
  }

  /// Products from one approved tenant. Never use an unfiltered product list
  /// for a pharmacy-specific view: RLS allows public reads of all approved
  /// tenants, so the tenant filter must be explicit.
  Future<List<Product>> getMarketplaceProducts({
    required int pharmacyId,
    String? category,
    String? query,
  }) async {
    var builder = client
        .from('products')
        .select()
        .eq('pharmacy_id', pharmacyId)
        .eq('active', true);

    if (category != null && category.isNotEmpty && category != 'الكل') {
      builder = builder.eq('category', category);
    }
    final text = (query ?? '').trim();
    if (text.isNotEmpty) {
      final safe = _safeSearch(text);
      builder = builder.or('name.ilike.%$safe%,description.ilike.%$safe%');
    }

    final rows = await builder.order('id');
    return rows.map((row) => Product.fromMap(row)).toList();
  }

  /// Equivalent offers across approved tenants, for price comparison.
  Future<List<ProductOffer>> getProductOffers({
    String? category,
    String? query,
  }) async {
    final pharmacies = await getApprovedPharmacies();
    if (pharmacies.isEmpty) return const <ProductOffer>[];

    final ids = pharmacies.map((item) => item.id).toList();
    var builder = client
        .from('products')
        .select()
        .eq('active', true)
        .inFilter('pharmacy_id', ids);

    if (category != null && category.isNotEmpty && category != 'الكل') {
      builder = builder.eq('category', category);
    }
    final text = (query ?? '').trim();
    if (text.isNotEmpty) {
      final safe = _safeSearch(text);
      builder = builder.or('name.ilike.%$safe%,description.ilike.%$safe%');
    }

    final rows = await builder.order('price');
    final byId = <int, PharmacyListing>{
      for (final pharmacy in pharmacies) pharmacy.id: pharmacy,
    };
    final offers = <ProductOffer>[];
    for (final row in rows) {
      final product = Product.fromMap(row);
      final pharmacy = byId[_asInt(row['pharmacy_id'])];
      if (pharmacy == null || product.id == null || product.stock <= 0) {
        continue;
      }
      offers.add(ProductOffer(pharmacy: pharmacy, product: product));
    }
    return offers;
  }

  // -------------------------------------------------------------- cart

  Future<List<CartItem>> getCart(int userId) async {
    final rows = await client
        .from('cart_items')
        .select('id, user_id, quantity, product:products(*)')
        .eq('user_id', userId)
        .order('id');

    final items = <CartItem>[];
    for (final row in rows) {
      final product = row['product'];
      if (product is! Map) continue;
      items.add(CartItem(
        id: _asInt(row['id']),
        userId: _asInt(row['user_id'], userId),
        product: Product.fromMap(_map(product)),
        quantity: _asInt(row['quantity'], 1),
      ));
    }
    return items;
  }

  Future<void> addToCart(int userId, int productId, {int quantity = 1}) async {
    await client.rpc('add_to_cart', params: {
      'p_product_id': productId,
      'p_quantity': quantity,
    });
  }

  Future<void> setCartQuantity(int cartItemId, int quantity) async {
    if (quantity <= 0) {
      await removeCartItem(cartItemId);
      return;
    }
    await client
        .from('cart_items')
        .update({'quantity': quantity}).eq('id', cartItemId);
  }

  Future<void> removeCartItem(int cartItemId) async {
    await client.from('cart_items').delete().eq('id', cartItemId);
  }

  Future<void> clearCart(int userId) async {
    await client.from('cart_items').delete().eq('user_id', userId);
  }

  // --------------------------------------------------------- addresses

  Map<String, dynamic> _addressMap(Address address) => {
        'user_id': address.userId,
        'label': address.label,
        'city': address.city,
        'district': address.district,
        'street': address.street,
        'building': address.building,
        'phone': address.phone,
        'is_default': address.isDefault,
      };

  Future<List<Address>> getAddresses(int userId) async {
    final rows = await client
        .from('addresses')
        .select()
        .eq('user_id', userId)
        .order('is_default', ascending: false)
        .order('id');
    return rows.map((row) => Address.fromMap(row)).toList();
  }

  Future<Address> insertAddress(Address address) async {
    final row = await client
        .from('addresses')
        .insert(_addressMap(address))
        .select()
        .single();
    return Address.fromMap(row);
  }

  Future<void> updateAddress(Address address) async {
    final id = address.id;
    if (id == null) throw ArgumentError('address.id is required');
    final data = _addressMap(address)..remove('user_id');
    await client.from('addresses').update(data).eq('id', id);
  }

  Future<void> deleteAddress(int id) async {
    await client.from('addresses').delete().eq('id', id);
  }

  Future<void> setDefaultAddress(int id) async {
    await client.rpc('set_default_address', params: {'p_id': id});
  }

  // ------------------------------------------------------------ orders

  Order _orderFromRow(Map<String, dynamic> row) {
    final rawItems = row['items'];
    final items = <OrderItem>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map) items.add(OrderItem.fromMap(_map(item)));
      }
    }
    return Order.fromMap(row).copyWith(items: items);
  }

  Future<List<Order>> getOrders(int userId, {bool all = false}) async {
    var builder = client.from('orders').select('*, items:order_items(*)');
    if (!all) builder = builder.eq('user_id', userId);
    final rows = await builder.order('created_at', ascending: false);
    return rows.map((row) => _orderFromRow(row)).toList();
  }

  Future<Order?> getOrder(int orderId) async {
    final row = await client
        .from('orders')
        .select('*, items:order_items(*)')
        .eq('id', orderId)
        .maybeSingle();
    if (row == null) return null;
    return _orderFromRow(row);
  }

  Future<Order> checkout({
    required int addressId,
    required String paymentMethod,
    String notes = '',
    String? clientOrderId,
  }) async {
    dynamic result;
    final token = clientOrderId?.trim();
    if (token != null && token.isNotEmpty) {
      try {
        result = await client.rpc('checkout', params: {
          'p_address_id': addressId,
          'p_payment_method': paymentMethod,
          'p_notes': notes,
          'p_client_order_id': token,
        });
      } on PostgrestException catch (error) {
        // Phase 4 لم تُشغّل بعد: نكمل بالنسخة القديمة بدل تعطيل الطلب.
        if (!_isMissingCheckoutRpc(error)) rethrow;
        result = await client.rpc('checkout', params: {
          'p_address_id': addressId,
          'p_payment_method': paymentMethod,
          'p_notes': notes,
        });
      }
    } else {
      result = await client.rpc('checkout', params: {
        'p_address_id': addressId,
        'p_payment_method': paymentMethod,
        'p_notes': notes,
      });
    }

    final orderId = _asInt(result);
    final row = await client
        .from('orders')
        .select('*, items:order_items(*)')
        .eq('id', orderId)
        .single();
    return _orderFromRow(row);
  }

  bool _isMissingCheckoutRpc(PostgrestException error) {
    final code = error.code ?? '';
    final message = error.message.toLowerCase();
    return code == 'PGRST202' ||
        code == 'PGRST203' ||
        message.contains('could not find the function') ||
        message.contains('function public.checkout');
  }

  Future<void> updateOrderStatus(int orderId, String status) async {
    await client.rpc('set_order_status', params: {
      'p_order_id': orderId,
      'p_status': status,
    });
  }

  // --------------------------------------------------------- reminders

  Map<String, dynamic> _reminderMap(Reminder reminder) => {
        'user_id': reminder.userId,
        'medicine': reminder.medicine,
        'dosage': reminder.dosage,
        'time': reminder.time,
        'frequency': reminder.frequency,
        'active': reminder.active,
        'last_taken': reminder.lastTaken.isEmpty ? null : reminder.lastTaken,
      };

  Future<List<Reminder>> getReminders(int userId) async {
    final rows = await client
        .from('reminders')
        .select()
        .eq('user_id', userId)
        .order('id');
    return rows.map((row) => Reminder.fromMap(row)).toList();
  }

  Future<Reminder> insertReminder(Reminder reminder) async {
    final row = await client
        .from('reminders')
        .insert(_reminderMap(reminder))
        .select()
        .single();
    return Reminder.fromMap(row);
  }

  Future<void> updateReminder(Reminder reminder) async {
    final id = reminder.id;
    if (id == null) throw ArgumentError('reminder.id is required');
    final data = _reminderMap(reminder)..remove('user_id');
    await client.from('reminders').update(data).eq('id', id);
  }

  Future<void> deleteReminder(int id) async {
    await client.from('reminders').delete().eq('id', id);
  }

  // ------------------------------------------------------ notifications

  Future<List<AppNotification>> getNotifications(int userId) async {
    final rows = await client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return rows.map((row) => AppNotification.fromMap(row)).toList();
  }

  Future<void> insertNotification(AppNotification item) async {
    await client.from('notifications').insert({
      'user_id': item.userId,
      'title': item.title,
      'body': item.body,
      'is_read': item.isRead,
    });
  }

  Future<void> markNotificationRead(int id, bool read) async {
    await client.from('notifications').update({'is_read': read}).eq('id', id);
  }

  Future<void> markAllNotificationsRead(int userId) async {
    await client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  // ------------------------------------------------------------- cards

  Map<String, dynamic> _cardMap(PaymentCard card) => {
        'user_id': card.userId,
        'holder': card.holder,
        'last4': card.last4,
        'expiry': card.expiry,
        'brand': card.brand,
        'is_default': card.isDefault,
      };

  Future<List<PaymentCard>> getCards(int userId) async {
    final rows = await client
        .from('cards')
        .select()
        .eq('user_id', userId)
        .order('is_default', ascending: false)
        .order('id');
    return rows.map((row) => PaymentCard.fromMap(row)).toList();
  }

  Future<PaymentCard> insertCard(PaymentCard card) async {
    final row = await client
        .from('cards')
        .insert(_cardMap(card))
        .select()
        .single();
    return PaymentCard.fromMap(row);
  }

  Future<void> deleteCard(int id) async {
    await client.from('cards').delete().eq('id', id);
  }

  Future<void> setDefaultCard(int id) async {
    // البطاقات معطلة حالياً، لكن الدالة جاهزة للمستقبل.
    final authId = _authId;
    if (authId == null) throw StateError('AUTH_REQUIRED');
    final card = await client.from('cards').select('user_id').eq('id', id).single();
    final userId = _asInt(card['user_id']);
    await client.from('cards').update({'is_default': false}).eq('user_id', userId);
    await client.from('cards').update({'is_default': true}).eq('id', id);
  }

  // ------------------------------------------------------------ admin

  Future<void> updateStock(int productId, int stock) async {
    await client.from('products').update({'stock': stock}).eq('id', productId);
  }

  // ----------------------------------------------------- prescriptions

  Future<int> submitPrescription({
    required int userId,
    required String notes,
    Uint8List? imageBytes,
    String? fileName,
    String? imagePath,
    String? imageUrl,
  }) async {
    var path = imagePath;
    var url = imageUrl;

    if (imageBytes != null) {
      final rawName = (fileName ?? 'prescription.jpg')
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final dot = rawName.lastIndexOf('.');
      final ext = dot >= 0 ? rawName.substring(dot + 1).toLowerCase() : 'jpg';
      final contentType = switch (ext) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'heic' => 'image/heic',
        _ => 'image/jpeg',
      };
      path =
          '$userId/${DateTime.now().millisecondsSinceEpoch}_$rawName';
      await client.storage.from('prescriptions').uploadBinary(
            path,
            imageBytes,
            fileOptions: FileOptions(contentType: contentType),
          );
      url = null;
    }

    final row = await client
        .from('prescriptions')
        .insert({
          'user_id': userId,
          'notes': notes,
          'image_path': path,
          'image_url': url,
        })
        .select('id')
        .single();
    return _asInt(row['id']);
  }

  Future<List<Map<String, dynamic>>> getPrescriptions({bool all = false}) async {
    var builder = client.from('prescriptions').select();
    final rows = await builder.order('created_at', ascending: false);
    return rows.map((row) => _map(row)).toList();
  }

  // ------------------------------------------------------------ support

  Future<void> submitSupportTicket({
    required int userId,
    required String subject,
    required String message,
  }) async {
    await client.from('support_tickets').insert({
      'user_id': userId,
      'subject': subject,
      'message': message,
    });
  }

  // ---------------------------------------------------------- favorites

  Future<Set<int>> getFavoriteIds(int userId) async {
    final rows = await client.from('favorites').select('product_id').eq('user_id', userId);
    return rows.map((row) => _asInt(row['product_id'])).toSet();
  }

  Future<void> toggleFavorite(int userId, int productId, bool favorite) async {
    if (favorite) {
      await client.from('favorites').upsert({
        'user_id': userId,
        'product_id': productId,
      });
    } else {
      await client
          .from('favorites')
          .delete()
          .eq('user_id', userId)
          .eq('product_id', productId);
    }
  }

  // -------------------------------------------------------- consultations

  Future<int> createConsultation({
    required int userId,
    required String topic,
    required String notes,
    String? scheduledAt,
  }) async {
    final row = await client
        .from('consultations')
        .insert({
          'user_id': userId,
          'topic': topic,
          'notes': notes,
          'scheduled_at': scheduledAt,
        })
        .select('id')
        .single();
    return _asInt(row['id']);
  }

  Future<List<Map<String, dynamic>>> getConsultations() async {
    const select =
        '*, profile:profiles!consultations_user_id_fkey(name,email,phone)';
    try {
      final rows = await client
          .from('consultations')
          .select(select)
          .order('last_message_at', ascending: false, nullsFirst: false)
          .order('created_at', ascending: false);
      return rows.map((row) => _map(row)).toList();
    } catch (_) {
      // يظل التطبيق قادراً على عرض المحادثات قبل تشغيل phase5_chat.sql.
      final rows = await client
          .from('consultations')
          .select(select)
          .order('created_at', ascending: false);
      return rows.map((row) => _map(row)).toList();
    }
  }

  Future<void> updateConsultationStatus(int id, String status) async {
    await client
        .from('consultations')
        .update({'status': status}).eq('id', id);
  }

  Future<List<Map<String, dynamic>>> getConsultationMessages(
    int id, {
    DateTime? before,
    int limit = 200,
  }) async {
    var builder = client
        .from('consultation_messages')
        .select()
        .eq('consultation_id', id);
    if (before != null) {
      builder = builder.lt(
        'created_at',
        before.toUtc().toIso8601String(),
      );
    }
    // نقرأ الأحدث فقط ثم نعكسها لتبقى المحادثة مرتبة من الأقدم إلى الأحدث.
    final rows = await builder
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.reversed.map((row) => _map(row)).toList();
  }

  Future<void> sendConsultationMessage({
    required int consultationId,
    required String body,
    bool pharmacist = false,
    String kind = 'text',
    String? mediaPath,
    String? mediaMime,
    String? mediaName,
    int? mediaSize,
    int? durationMs,
    int? width,
    int? height,
    String? clientId,
  }) async {
    final payload = <String, dynamic>{
      'consultation_id': consultationId,
      'sender': pharmacist ? 'pharmacist' : 'user',
      'body': body,
      'kind': kind,
      'media_path': mediaPath,
      'media_mime': mediaMime,
      'media_name': mediaName,
      'media_size': mediaSize,
      'duration_ms': durationMs,
      'width': width,
      'height': height,
      'client_id': clientId,
    };
    try {
      await client.from('consultation_messages').insert(payload);
    } catch (error) {
      final code = error is PostgrestException ? error.code : null;
      // نفس client_id تعني أن الرسالة وصلت سابقاً لكن الرد ضاع مع الشبكة.
      if (code == '23505' && clientId != null) {
        return;
      }
      // توافق مع قاعدة بيانات لم يُشغّل عليها ملف الترحيل بعد.
      if ((code == 'PGRST204' || code == '42703') &&
          kind == 'text' &&
          mediaPath == null) {
        await client.from('consultation_messages').insert({
          'consultation_id': consultationId,
          'sender': pharmacist ? 'pharmacist' : 'user',
          'body': body,
        });
        return;
      }
      rethrow;
    }
  }

  Future<String> uploadChatMedia({
    required int consultationId,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    final conversation = await client
        .from('consultations')
        .select('user_id')
        .eq('id', consultationId)
        .single();
    final ownerId = _asInt(conversation['user_id']);
    final safeName = fileName
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')
        .trim();
    final name = safeName.isEmpty
        ? '${DateTime.now().millisecondsSinceEpoch}'
        : safeName;
    final path =
        '$ownerId/$consultationId/${DateTime.now().millisecondsSinceEpoch}_$name';
    await client.storage.from('chat-media').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType),
        );
    return path;
  }

  Future<void> sendChatMedia({
    required int consultationId,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String kind,
    bool pharmacist = false,
    int? durationMs,
    int? width,
    int? height,
  }) async {
    final path = await uploadChatMedia(
      consultationId: consultationId,
      bytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
    );
    final body = switch (kind) {
      'image' => 'صورة',
      'audio' => 'رسالة صوتية',
      _ => 'مرفق',
    };
    await sendConsultationMessage(
      consultationId: consultationId,
      body: body,
      pharmacist: pharmacist,
      kind: kind,
      mediaPath: path,
      mediaMime: mimeType,
      mediaName: fileName,
      mediaSize: bytes.length,
      durationMs: durationMs,
      width: width,
      height: height,
      clientId: '${DateTime.now().microsecondsSinceEpoch}',
    );
  }

  Future<String?> createChatMediaUrl(String path) async {
    if (path.trim().isEmpty) return null;
    return client.storage.from('chat-media').createSignedUrl(path, 3600);
  }

  Future<void> markConsultationRead(
    int consultationId, {
    required bool asPharmacist,
  }) async {
    try {
      await client.rpc(
        'mark_consultation_read',
        params: {
          'p_consultation_id': consultationId,
          'p_as_pharmacist': asPharmacist,
        },
      );
    } catch (_) {
      // القراءة لا يجب أن تمنع تحميل المحادثة قبل تطبيق ترحيل SQL.
    }
  }
}
