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
        id: map['id'] as int?,
        name: (map['name'] ?? '') as String,
        email: (map['email'] ?? '') as String,
        phone: (map['phone'] ?? '') as String,
        password: (map['password'] ?? '') as String,
        role: (map['role'] ?? 'customer') as String,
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
      };

  factory Product.fromMap(Map<String, dynamic> map) => Product(
        id: map['id'] as int?,
        name: (map['name'] ?? '') as String,
        description: (map['description'] ?? '') as String,
        price: (map['price'] as num? ?? 0).toDouble(),
        oldPrice: (map['old_price'] as num? ?? 0).toDouble(),
        category: (map['category'] ?? '') as String,
        stock: (map['stock'] as num? ?? 0).toInt(),
        requiresPrescription: (map['requires_prescription'] ?? 0) == 1,
        rating: (map['rating'] as num? ?? 4.5).toDouble(),
        sold: (map['sold'] as num? ?? 0).toInt(),
      );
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
        id: map['id'] as int?,
        userId: (map['user_id'] as num? ?? 0).toInt(),
        label: (map['label'] ?? '') as String,
        city: (map['city'] ?? '') as String,
        district: (map['district'] ?? '') as String,
        street: (map['street'] ?? '') as String,
        building: (map['building'] ?? '') as String,
        phone: (map['phone'] ?? '') as String,
        isDefault: (map['is_default'] ?? 0) == 1,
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
        id: map['id'] as int?,
        orderId: (map['order_id'] as num? ?? 0).toInt(),
        productId: (map['product_id'] as num? ?? 0).toInt(),
        name: (map['name'] ?? '') as String,
        price: (map['price'] as num? ?? 0).toDouble(),
        quantity: (map['quantity'] as num? ?? 1).toInt(),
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
        id: map['id'] as int?,
        userId: (map['user_id'] as num? ?? 0).toInt(),
        status: (map['status'] ?? 'pending') as String,
        subtotal: (map['subtotal'] as num? ?? 0).toDouble(),
        deliveryFee: (map['delivery_fee'] as num? ?? 0).toDouble(),
        total: (map['total'] as num? ?? 0).toDouble(),
        addressId: map['address_id'] as int?,
        addressText: (map['address_text'] ?? '') as String,
        paymentMethod: (map['payment_method'] ?? 'cash') as String,
        notes: (map['notes'] ?? '') as String,
        createdAt: (map['created_at'] ?? '') as String,
      );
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
        id: map['id'] as int?,
        userId: (map['user_id'] as num? ?? 0).toInt(),
        medicine: (map['medicine'] ?? '') as String,
        dosage: (map['dosage'] ?? '') as String,
        time: (map['time'] ?? '') as String,
        frequency: (map['frequency'] ?? 'يومياً') as String,
        active: (map['active'] ?? 1) == 1,
        lastTaken: (map['last_taken'] ?? '') as String,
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
        id: map['id'] as int?,
        userId: (map['user_id'] as num? ?? 0).toInt(),
        title: (map['title'] ?? '') as String,
        body: (map['body'] ?? '') as String,
        isRead: (map['is_read'] ?? 0) == 1,
        createdAt: (map['created_at'] ?? '') as String,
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
        id: map['id'] as int?,
        userId: (map['user_id'] as num? ?? 0).toInt(),
        holder: (map['holder'] ?? '') as String,
        last4: (map['last4'] ?? '') as String,
        expiry: (map['expiry'] ?? '') as String,
        brand: (map['brand'] ?? 'mada') as String,
        isDefault: (map['is_default'] ?? 0) == 1,
      );
}
