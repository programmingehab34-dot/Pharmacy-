int _asInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _asDouble(dynamic value, [double fallback = 0]) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

bool _asBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.toLowerCase();
    if (normalized == 'true' || normalized == '1') return true;
    if (normalized == 'false' || normalized == '0') return false;
  }
  return fallback;
}

String _asString(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

class AppUser {
  final int? id;
  final String name;
  final String email;
  final String phone;
  final String password;
  final String role;

  const AppUser({
    this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    this.role = 'customer',
  });

  bool get isAdmin => role == 'admin';

  AppUser copyWith({
    int? id,
    String? name,
    String? email,
    String? phone,
    String? password,
    String? role,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      role: role ?? this.role,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'role': role,
      };

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        id: map['id'] == null ? null : _asInt(map['id']),
        name: _asString(map['name']),
        email: _asString(map['email']),
        phone: _asString(map['phone']),
        password: _asString(map['password']),
        role: _asString(map['role'], 'customer'),
      );
}

class Product {
  final int? id;
  final String name;
  final String description;
  final double price;
  final double oldPrice;
  final String category;
  final int stock;
  final bool requiresPrescription;
  final double rating;
  final int sold;
  final String? imageUrl;

  const Product({
    this.id,
    required this.name,
    required this.description,
    required this.price,
    this.oldPrice = 0,
    required this.category,
    this.stock = 0,
    this.requiresPrescription = false,
    this.rating = 4.5,
    this.sold = 0,
    this.imageUrl,
  });

  bool get inStock => stock > 0;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'price': price,
        'old_price': oldPrice,
        'category': category,
        'stock': stock,
        'requires_prescription': requiresPrescription ? 1 : 0,
        'rating': rating,
        'sold': sold,
        'image_url': imageUrl,
      };

  factory Product.fromMap(Map<String, dynamic> map) {
    final image = _asString(map['image_url']).trim();
    return Product(
      id: map['id'] == null ? null : _asInt(map['id']),
      name: _asString(map['name']),
      description: _asString(map['description']),
      price: _asDouble(map['price']),
      oldPrice: _asDouble(map['old_price']),
      category: _asString(map['category']),
      stock: _asInt(map['stock']),
      requiresPrescription: _asBool(map['requires_prescription']),
      rating: _asDouble(map['rating'], 4.5),
      sold: _asInt(map['sold']),
      imageUrl: image.isEmpty ? null : image,
    );
  }
}

class CartItem {
  final int id;
  final int userId;
  final Product product;
  final int quantity;

  const CartItem({
    required this.id,
    required this.userId,
    required this.product,
    required this.quantity,
  });

  double get lineTotal => product.price * quantity;

  CartItem copyWith({int? quantity}) => CartItem(
        id: id,
        userId: userId,
        product: product,
        quantity: quantity ?? this.quantity,
      );
}

class Address {
  final int? id;
  final int userId;
  final String label;
  final String city;
  final String district;
  final String street;
  final String building;
  final String phone;
  final bool isDefault;

  const Address({
    this.id,
    required this.userId,
    required this.label,
    required this.city,
    required this.district,
    required this.street,
    this.building = '',
    required this.phone,
    this.isDefault = false,
  });

  String get fullAddress {
    final parts = <String>[
      city,
      district,
      street,
      if (building.isNotEmpty) building,
    ];
    return parts.where((e) => e.trim().isNotEmpty).join('، ');
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'label': label,
        'city': city,
        'district': district,
        'street': street,
        'building': building,
        'phone': phone,
        'is_default': isDefault ? 1 : 0,
      };

  factory Address.fromMap(Map<String, dynamic> map) => Address(
        id: map['id'] == null ? null : _asInt(map['id']),
        userId: _asInt(map['user_id']),
        label: _asString(map['label']),
        city: _asString(map['city']),
        district: _asString(map['district']),
        street: _asString(map['street']),
        building: _asString(map['building']),
        phone: _asString(map['phone']),
        isDefault: _asBool(map['is_default']),
      );
}

class OrderItem {
  final int? id;
  final int orderId;
  final int productId;
  final String name;
  final double price;
  final int quantity;

  const OrderItem({
    this.id,
    this.orderId = 0,
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
  });

  double get lineTotal => price * quantity;

  Map<String, dynamic> toMap() => {
        'id': id,
        'order_id': orderId,
        'product_id': productId,
        'name': name,
        'price': price,
        'quantity': quantity,
      };

  factory OrderItem.fromMap(Map<String, dynamic> map) => OrderItem(
        id: map['id'] == null ? null : _asInt(map['id']),
        orderId: _asInt(map['order_id']),
        productId: _asInt(map['product_id']),
        name: _asString(map['name']),
        price: _asDouble(map['price']),
        quantity: _asInt(map['quantity'], 1),
      );
}

class Order {
  final int? id;
  final int userId;
  final String status;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final int? addressId;
  final String addressText;
  final String paymentMethod;
  final String notes;
  final String createdAt;
  final List<OrderItem> items;

  const Order({
    this.id,
    required this.userId,
    required this.status,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    this.addressId,
    required this.addressText,
    required this.paymentMethod,
    this.notes = '',
    required this.createdAt,
    this.items = const [],
  });

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  Order copyWith({
    int? id,
    String? status,
    List<OrderItem>? items,
  }) {
    return Order(
      id: id ?? this.id,
      userId: userId,
      status: status ?? this.status,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      total: total,
      addressId: addressId,
      addressText: addressText,
      paymentMethod: paymentMethod,
      notes: notes,
      createdAt: createdAt,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'status': status,
        'subtotal': subtotal,
        'delivery_fee': deliveryFee,
        'total': total,
        'address_id': addressId,
        'address_text': addressText,
        'payment_method': paymentMethod,
        'notes': notes,
        'created_at': createdAt,
      };

  factory Order.fromMap(Map<String, dynamic> map) => Order(
        id: map['id'] == null ? null : _asInt(map['id']),
        userId: _asInt(map['user_id']),
        status: _asString(map['status'], 'pending'),
        subtotal: _asDouble(map['subtotal']),
        deliveryFee: _asDouble(map['delivery_fee']),
        total: _asDouble(map['total']),
        addressId: map['address_id'] == null ? null : _asInt(map['address_id']),
        addressText: _asString(map['address_text']),
        paymentMethod: _asString(map['payment_method'], 'cash'),
        notes: _asString(map['notes']),
        createdAt: _asString(map['created_at']),
      );
}

/// إعدادات المتجر القادمة من جدول app_settings.
/// القيم الافتراضية تطابق ما كان مثبتاً في التطبيق قبل المرحلة الثانية.
class StoreSettings {
  final double deliveryFee;
  final double freeDeliveryThreshold;
  final String currency;
  final String pharmacyPhone;
  final String pharmacyAddress;
  final String supportHours;

  const StoreSettings({
    this.deliveryFee = 1000,
    this.freeDeliveryThreshold = 10000,
    this.currency = 'YER',
    this.pharmacyPhone = '',
    this.pharmacyAddress = '',
    this.supportHours = '',
  });

  factory StoreSettings.fromRows(List<Map<String, dynamic>> rows) {
    final values = <String, dynamic>{};
    for (final row in rows) {
      final key = _asString(row['key']);
      if (key.isNotEmpty) values[key] = row['value'];
    }

    double number(String key, double fallback) {
      final value = values[key];
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? fallback;
      return fallback;
    }

    String text(String key, String fallback) {
      final value = values[key];
      if (value == null) return fallback;
      return value.toString();
    }

    return StoreSettings(
      deliveryFee: number('delivery_fee', 1000),
      freeDeliveryThreshold: number('free_delivery_threshold', 10000),
      currency: text('currency', 'YER'),
      pharmacyPhone: text('pharmacy_phone', ''),
      pharmacyAddress: text('pharmacy_address', ''),
      supportHours: text('support_hours', ''),
    );
  }
}

class Reminder {
  final int? id;
  final int userId;
  final String medicine;
  final String dosage;
  final String time;
  final String frequency;
  final bool active;
  final String lastTaken;

  const Reminder({
    this.id,
    required this.userId,
    required this.medicine,
    required this.dosage,
    required this.time,
    this.frequency = 'يومياً',
    this.active = true,
    this.lastTaken = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'medicine': medicine,
        'dosage': dosage,
        'time': time,
        'frequency': frequency,
        'active': active ? 1 : 0,
        'last_taken': lastTaken,
      };

  factory Reminder.fromMap(Map<String, dynamic> map) => Reminder(
        id: map['id'] == null ? null : _asInt(map['id']),
        userId: _asInt(map['user_id']),
        medicine: _asString(map['medicine']),
        dosage: _asString(map['dosage']),
        time: _asString(map['time']),
        frequency: _asString(map['frequency'], 'يومياً'),
        active: _asBool(map['active'], true),
        lastTaken: _asString(map['last_taken']),
      );
}

class AppNotification {
  final int? id;
  final int userId;
  final String title;
  final String body;
  final bool isRead;
  final String createdAt;

  const AppNotification({
    this.id,
    required this.userId,
    required this.title,
    required this.body,
    this.isRead = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'body': body,
        'is_read': isRead ? 1 : 0,
        'created_at': createdAt,
      };

  factory AppNotification.fromMap(Map<String, dynamic> map) => AppNotification(
        id: map['id'] == null ? null : _asInt(map['id']),
        userId: _asInt(map['user_id']),
        title: _asString(map['title']),
        body: _asString(map['body']),
        isRead: _asBool(map['is_read']),
        createdAt: _asString(map['created_at']),
      );
}

class PaymentCard {
  final int? id;
  final int userId;
  final String holder;
  final String last4;
  final String expiry;
  final String brand;
  final bool isDefault;

  const PaymentCard({
    this.id,
    required this.userId,
    required this.holder,
    required this.last4,
    required this.expiry,
    this.brand = 'mada',
    this.isDefault = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'holder': holder,
        'last4': last4,
        'expiry': expiry,
        'brand': brand,
        'is_default': isDefault ? 1 : 0,
      };

  factory PaymentCard.fromMap(Map<String, dynamic> map) => PaymentCard(
        id: map['id'] == null ? null : _asInt(map['id']),
        userId: _asInt(map['user_id']),
        holder: _asString(map['holder']),
        last4: _asString(map['last4']),
        expiry: _asString(map['expiry']),
        brand: _asString(map['brand'], 'mada'),
        isDefault: _asBool(map['is_default']),
      );
}

/// A publicly visible pharmacy in the Pharmeasy marketplace.
class PharmacyListing {
  final int id;
  final String slug;
  final String name;
  final String description;
  final String status;
  final String phone;
  final String email;
  final String addressText;
  final String? logoUrl;
  final String? coverUrl;

  const PharmacyListing({
    required this.id,
    required this.slug,
    required this.name,
    this.description = '',
    this.status = 'approved',
    this.phone = '',
    this.email = '',
    this.addressText = '',
    this.logoUrl,
    this.coverUrl,
  });

  factory PharmacyListing.fromMap(Map<String, dynamic> map) => PharmacyListing(
        id: _asInt(map['id']),
        slug: _asString(map['slug']),
        name: _asString(map['name'], 'صيدلية'),
        description: _asString(map['description']),
        status: _asString(map['status'], 'approved'),
        phone: _asString(map['phone']),
        email: _asString(map['email']),
        addressText: _asString(map['address_text']),
        logoUrl: map['logo_url'] == null ? null : _asString(map['logo_url']),
        coverUrl: map['cover_url'] == null ? null : _asString(map['cover_url']),
      );
}

/// One product offer from a specific approved pharmacy.
class ProductOffer {
  final PharmacyListing pharmacy;
  final Product product;

  const ProductOffer({required this.pharmacy, required this.product});

  int get pharmacyId => pharmacy.id;
}
