import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = join(await getDatabasesPath(), 'al_ola_pharmacy.db');
    _db = await openDatabase(dbPath, version: 1, onCreate: _onCreate);
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        phone TEXT NOT NULL,
        password TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'customer',
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        price REAL NOT NULL,
        old_price REAL NOT NULL DEFAULT 0,
        category TEXT NOT NULL,
        stock INTEGER NOT NULL DEFAULT 0,
        requires_prescription INTEGER NOT NULL DEFAULT 0,
        rating REAL NOT NULL DEFAULT 4.5,
        sold INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE cart_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        UNIQUE(user_id, product_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE addresses(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        label TEXT NOT NULL,
        city TEXT NOT NULL,
        district TEXT NOT NULL,
        street TEXT NOT NULL,
        building TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE orders(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        subtotal REAL NOT NULL,
        delivery_fee REAL NOT NULL,
        total REAL NOT NULL,
        address_id INTEGER,
        address_text TEXT NOT NULL,
        payment_method TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE order_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE reminders(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        medicine TEXT NOT NULL,
        dosage TEXT NOT NULL,
        time TEXT NOT NULL,
        frequency TEXT NOT NULL DEFAULT 'يومياً',
        active INTEGER NOT NULL DEFAULT 1,
        last_taken TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE notifications(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE cards(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        holder TEXT NOT NULL,
        last4 TEXT NOT NULL,
        expiry TEXT NOT NULL,
        brand TEXT NOT NULL DEFAULT 'mada',
        is_default INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE settings(
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await _seed(db);
  }

  Future<void> _seed(Database db) async {
    final now = DateTime.now();
    final demoUserId = await db.insert('users', {
      'name': 'عبدالله العتيبي',
      'email': 'demo@alola.com',
      'phone': '0554829103',
      'password': '123456',
      'role': 'customer',
      'created_at': now.toIso8601String(),
    });
    await db.insert('users', {
      'name': 'مدير الصيدلية',
      'email': 'admin@alola.com',
      'phone': '0500000000',
      'password': 'admin123',
      'role': 'admin',
      'created_at': now.toIso8601String(),
    });

    final products = <Map<String, dynamic>>[
      {
        'name': 'بانادول أدفانس 500 مجم',
        'description':
            'مسكن وخافض للحرارة يحتوي على الباراسيتامول، مناسب للصداع وآلام الجسم. عبوة 24 قرصاً.',
        'price': 1800.0,
        'old_price': 2200.0,
        'category': 'مسكنات',
        'stock': 120,
        'requires_prescription': 0,
        'rating': 4.8,
        'sold': 540,
      },
      {
        'name': 'بروفين 400 مجم',
        'description':
            'مضاد للالتهابات ومسكن للآلام، يستخدم للصداع وآلام العضلات والمفاصل. عبوة 20 قرصاً.',
        'price': 1500.0,
        'old_price': 0.0,
        'category': 'مسكنات',
        'stock': 110,
        'requires_prescription': 0,
        'rating': 4.6,
        'sold': 320,
      },
      {
        'name': 'أوجمنتين 1 جم',
        'description':
            'مضاد حيوي واسع المجال بوصفة طبية، يستخدم لعلاج الالتهابات البكتيرية. عبوة 14 قرصاً.',
        'price': 4500.0,
        'old_price': 5200.0,
        'category': 'مضادات حيوية',
        'stock': 45,
        'requires_prescription': 1,
        'rating': 4.7,
        'sold': 210,
      },
      {
        'name': 'فيتامين د 5000 وحدة',
        'description':
            'مكمل غذائي لدعم صحة العظام والمناعة، كبسولات سهلة البلع. عبوة 60 كبسولة.',
        'price': 3200.0,
        'old_price': 3900.0,
        'category': 'فيتامينات',
        'stock': 90,
        'requires_prescription': 0,
        'rating': 4.9,
        'sold': 610,
      },
      {
        'name': 'أوميجا 3 بلس',
        'description':
            'زيت السمك عالي التركيز لدعم القلب والدماغ، خالٍ من الجلوتين. عبوة 60 كبسولة.',
        'price': 5600.0,
        'old_price': 0.0,
        'category': 'فيتامينات',
        'stock': 60,
        'requires_prescription': 0,
        'rating': 4.7,
        'sold': 280,
      },
      {
        'name': 'زنك + فيتامين سي',
        'description':
            'تركيبة لدعم المناعة وحماية الخلايا من الأكسدة، أقراص قابلة للمضغ. عبوة 30 قرصاً.',
        'price': 2900.0,
        'old_price': 3400.0,
        'category': 'فيتامينات',
        'stock': 85,
        'requires_prescription': 0,
        'rating': 4.5,
        'sold': 190,
      },
      {
        'name': 'كريم سيرافي المرطب',
        'description':
            'مرطب يومي يحتوي على السيراميد والهيالورونيك، مناسب للبشرة الجافة والحساسة. 340 مل.',
        'price': 8900.0,
        'old_price': 9900.0,
        'category': 'العناية بالبشرة',
        'stock': 40,
        'requires_prescription': 0,
        'rating': 4.8,
        'sold': 150,
      },
      {
        'name': 'واقي شمس SPF 50',
        'description':
            'واقٍ شمسي واسع الطيف بملمس خفيف، يحمي من أشعة UVA وUVB. 50 مل.',
        'price': 6400.0,
        'old_price': 0.0,
        'category': 'العناية بالبشرة',
        'stock': 55,
        'requires_prescription': 0,
        'rating': 4.6,
        'sold': 230,
      },
      {
        'name': 'حليب أطفال المرحلة 2',
        'description':
            'حليب نمو للأطفال من 6 إلى 12 شهراً، غني بالحديد والفيتامينات. 800 جم.',
        'price': 7200.0,
        'old_price': 7800.0,
        'category': 'الأم والطفل',
        'stock': 80,
        'requires_prescription': 0,
        'rating': 4.7,
        'sold': 340,
      },
      {
        'name': 'حفاضات مقاس 4',
        'description':
            'حفاضات فائقة الامتصاص بملمس قطني، مناسبة للأطفال من 9 إلى 14 كجم. عبوة 64 حفاضة.',
        'price': 9500.0,
        'old_price': 10500.0,
        'category': 'الأم والطفل',
        'stock': 35,
        'requires_prescription': 0,
        'rating': 4.5,
        'sold': 410,
      },
      {
        'name': 'جلوكوفاج 500 مجم',
        'description':
            'دواء لتنظيم سكر الدم بوصفة طبية، يؤخذ مع الوجبات. عبوة 30 قرصاً.',
        'price': 2100.0,
        'old_price': 0.0,
        'category': 'السكري',
        'stock': 70,
        'requires_prescription': 1,
        'rating': 4.6,
        'sold': 260,
      },
      {
        'name': 'كونكور 5 مجم',
        'description':
            'دواء لعلاج ارتفاع ضغط الدم واضطرابات القلب بوصفة طبية. عبوة 30 قرصاً.',
        'price': 3400.0,
        'old_price': 0.0,
        'category': 'القلب والضغط',
        'stock': 65,
        'requires_prescription': 1,
        'rating': 4.7,
        'sold': 180,
      },
      {
        'name': 'بخاخ فنتولين',
        'description':
            'بخاخ موسع للشعب الهوائية، يستخدم عند نوبات الربو بوصفة طبية. 100 ميكروجرام.',
        'price': 2700.0,
        'old_price': 3100.0,
        'category': 'الجهاز التنفسي',
        'stock': 50,
        'requires_prescription': 1,
        'rating': 4.8,
        'sold': 300,
      },
      {
        'name': 'محلول ملحي للأنف',
        'description':
            'بخاخ محلول ملحي لترطيب وتنظيف الأنف، آمن للأطفال والكبار. 30 مل.',
        'price': 1200.0,
        'old_price': 0.0,
        'category': 'الجهاز التنفسي',
        'stock': 100,
        'requires_prescription': 0,
        'rating': 4.4,
        'sold': 520,
      },
    ];

    final productIds = <String, int>{};
    for (final product in products) {
      final id = await db.insert('products', product);
      productIds[product['name'] as String] = id;
    }

    await db.insert('addresses', {
      'user_id': demoUserId,
      'label': 'المنزل',
      'city': 'صنعاء',
      'district': 'حي العليا',
      'street': 'طريق الملك فهد',
      'building': 'مبنى 14، شقة 6',
      'phone': '0554829103',
      'is_default': 1,
    });
    await db.insert('addresses', {
      'user_id': demoUserId,
      'label': 'العمل',
      'city': 'صنعاء',
      'district': 'حي الورود',
      'street': 'شارع التخصصي',
      'building': 'برج الأعمال، الدور 3',
      'phone': '0554829103',
      'is_default': 0,
    });

    await db.insert('notifications', {
      'user_id': demoUserId,
      'title': 'طلبك في الطريق 🚚',
      'body': 'طلبك رقم #2 خرج من الصيدلية وسيصل خلال 30 دقيقة.',
      'is_read': 0,
      'created_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
    });
    await db.insert('notifications', {
      'user_id': demoUserId,
      'title': 'تذكير بموعد الدواء 💊',
      'body': 'حان وقت تناول فيتامين د 5000 وحدة.',
      'is_read': 0,
      'created_at': now.subtract(const Duration(hours: 6)).toIso8601String(),
    });
    await db.insert('notifications', {
      'user_id': demoUserId,
      'title': 'خصم 20% على الفيتامينات',
      'body': 'استفد من العرض على جميع منتجات الفيتامينات حتى نهاية الأسبوع.',
      'is_read': 1,
      'created_at': now.subtract(const Duration(days: 1)).toIso8601String(),
    });

    await db.insert('reminders', {
      'user_id': demoUserId,
      'medicine': 'بانادول 500 مجم',
      'dosage': 'قرص بعد الأكل',
      'time': '08:00',
      'frequency': 'يومياً',
      'active': 1,
      'last_taken': '',
    });
    await db.insert('reminders', {
      'user_id': demoUserId,
      'medicine': 'فيتامين د 5000 وحدة',
      'dosage': 'كبسولة مع الأكل',
      'time': '13:00',
      'frequency': 'يومياً',
      'active': 1,
      'last_taken': '',
    });
    await db.insert('reminders', {
      'user_id': demoUserId,
      'medicine': 'أوميجا 3 بلس',
      'dosage': 'كبسولة بعد العشاء',
      'time': '21:00',
      'frequency': 'يومياً',
      'active': 1,
      'last_taken': '',
    });

    await db.insert('cards', {
      'user_id': demoUserId,
      'holder': 'عبدالله العتيبي',
      'last4': '4242',
      'expiry': '08/27',
      'brand': 'mada',
      'is_default': 1,
    });

    final orderOneId = await db.insert('orders', {
      'user_id': demoUserId,
      'status': 'delivered',
      'subtotal': 6800.0,
      'delivery_fee': 0.0,
      'total': 6800.0,
      'address_id': 1,
      'address_text': 'صنعاء، حي العليا، طريق الملك فهد، مبنى 14، شقة 6',
      'payment_method': 'cash',
      'notes': '',
      'created_at': now.subtract(const Duration(days: 5)).toIso8601String(),
    });
    await db.insert('order_items', {
      'order_id': orderOneId,
      'product_id': productIds['بانادول أدفانس 500 مجم'],
      'name': 'بانادول أدفانس 500 مجم',
      'price': 1800.0,
      'quantity': 2,
    });
    await db.insert('order_items', {
      'order_id': orderOneId,
      'product_id': productIds['فيتامين د 5000 وحدة'],
      'name': 'فيتامين د 5000 وحدة',
      'price': 3200.0,
      'quantity': 1,
    });

    final orderTwoId = await db.insert('orders', {
      'user_id': demoUserId,
      'status': 'shipped',
      'subtotal': 4500.0,
      'delivery_fee': 1000.0,
      'total': 5500.0,
      'address_id': 1,
      'address_text': 'صنعاء، حي العليا، طريق الملك فهد، مبنى 14، شقة 6',
      'payment_method': 'card',
      'notes': 'يرجى الاتصال قبل الوصول',
      'created_at': now.subtract(const Duration(hours: 5)).toIso8601String(),
    });
    await db.insert('order_items', {
      'order_id': orderTwoId,
      'product_id': productIds['أوجمنتين 1 جم'],
      'name': 'أوجمنتين 1 جم',
      'price': 4500.0,
      'quantity': 1,
    });

    await db.insert('settings', {'key': 'current_user_id', 'value': '$demoUserId'});
    await db.insert('settings', {'key': 'onboarding_done', 'value': '0'});
  }

  // ---------------------------------------------------------------- users

  Future<AppUser?> login(String identifier, String password) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: '(email = ? OR phone = ?) AND password = ?',
      whereArgs: [identifier.trim(), identifier.trim(), password],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<AppUser?> getUser(int id) async {
    final db = await database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<AppUser?> getUserByEmail(String email) async {
    final db = await database;
    final rows = await db.query('users',
        where: 'email = ?', whereArgs: [email.trim()], limit: 1);
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<bool> userExists(String email, String phone) async {
    final db = await database;
    final rows = await db.query('users',
        where: 'email = ? OR phone = ?',
        whereArgs: [email.trim(), phone.trim()],
        limit: 1);
    return rows.isNotEmpty;
  }

  Future<int> insertUser(AppUser user) async {
    final db = await database;
    return db.insert('users', user.toMap()..remove('id'));
  }

  Future<void> updateUser(AppUser user) async {
    final db = await database;
    await db.update('users', user.toMap()..remove('id'),
        where: 'id = ?', whereArgs: [user.id]);
  }

  Future<bool> updatePassword(String identifier, String newPassword) async {
    final db = await database;
    final rows = await db.query('users',
        where: 'email = ? OR phone = ?',
        whereArgs: [identifier.trim(), identifier.trim()],
        limit: 1);
    if (rows.isEmpty) return false;
    await db.update('users', {'password': newPassword},
        where: 'id = ?', whereArgs: [rows.first['id']]);
    return true;
  }

  // ------------------------------------------------------------- settings

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> removeSetting(String key) async {
    final db = await database;
    await db.delete('settings', where: 'key = ?', whereArgs: [key]);
  }

  // ------------------------------------------------------------- products

  Future<List<Product>> getProducts({String? category, String? query}) async {
    final db = await database;
    final where = <String>[];
    final args = <Object?>[];
    if (category != null && category.isNotEmpty && category != 'الكل') {
      where.add('category = ?');
      args.add(category);
    }
    if (query != null && query.trim().isNotEmpty) {
      where.add('(name LIKE ? OR description LIKE ? OR category LIKE ?)');
      final like = '%${query.trim()}%';
      args.addAll([like, like, like]);
    }
    final rows = await db.query(
      'products',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sold DESC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> getProduct(int id) async {
    final db = await database;
    final rows = await db.query('products', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  Future<void> updateStock(int productId, int stock) async {
    final db = await database;
    await db.update('products', {'stock': stock},
        where: 'id = ?', whereArgs: [productId]);
  }

  // ----------------------------------------------------------------- cart

  Future<List<CartItem>> getCart(int userId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT c.id AS cart_id, c.user_id AS cart_user_id, c.quantity AS cart_quantity, p.*
      FROM cart_items c
      INNER JOIN products p ON p.id = c.product_id
      WHERE c.user_id = ?
      ORDER BY c.id DESC
    ''', [userId]);
    return rows.map((row) {
      return CartItem(
        id: (row['cart_id'] as num).toInt(),
        userId: (row['cart_user_id'] as num).toInt(),
        product: Product.fromMap(row),
        quantity: (row['cart_quantity'] as num).toInt(),
      );
    }).toList();
  }

  Future<void> addToCart(int userId, int productId, {int quantity = 1}) async {
    final db = await database;
    final existing = await db.query('cart_items',
        where: 'user_id = ? AND product_id = ?',
        whereArgs: [userId, productId],
        limit: 1);
    if (existing.isNotEmpty) {
      final current = (existing.first['quantity'] as num).toInt();
      await db.update('cart_items', {'quantity': current + quantity},
          where: 'id = ?', whereArgs: [existing.first['id']]);
    } else {
      await db.insert('cart_items', {
        'user_id': userId,
        'product_id': productId,
        'quantity': quantity,
      });
    }
  }

  Future<void> setCartQuantity(int cartId, int quantity) async {
    final db = await database;
    if (quantity <= 0) {
      await db.delete('cart_items', where: 'id = ?', whereArgs: [cartId]);
    } else {
      await db.update('cart_items', {'quantity': quantity},
          where: 'id = ?', whereArgs: [cartId]);
    }
  }

  Future<void> removeCartItem(int cartId) async {
    final db = await database;
    await db.delete('cart_items', where: 'id = ?', whereArgs: [cartId]);
  }

  Future<void> clearCart(int userId) async {
    final db = await database;
    await db.delete('cart_items', where: 'user_id = ?', whereArgs: [userId]);
  }

  // ------------------------------------------------------------ addresses

  Future<List<Address>> getAddresses(int userId) async {
    final db = await database;
    final rows = await db.query('addresses',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'is_default DESC, id DESC');
    return rows.map(Address.fromMap).toList();
  }

  Future<int> insertAddress(Address address) async {
    final db = await database;
    if (address.isDefault) {
      await db.update('addresses', {'is_default': 0},
          where: 'user_id = ?', whereArgs: [address.userId]);
    }
    return db.insert('addresses', address.toMap()..remove('id'));
  }

  Future<void> updateAddress(Address address) async {
    final db = await database;
    if (address.isDefault) {
      await db.update('addresses', {'is_default': 0},
          where: 'user_id = ?', whereArgs: [address.userId]);
    }
    await db.update('addresses', address.toMap()..remove('id'),
        where: 'id = ?', whereArgs: [address.id]);
  }

  Future<void> deleteAddress(int id) async {
    final db = await database;
    await db.delete('addresses', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setDefaultAddress(int userId, int id) async {
    final db = await database;
    await db.update('addresses', {'is_default': 0},
        where: 'user_id = ?', whereArgs: [userId]);
    await db.update('addresses', {'is_default': 1},
        where: 'id = ?', whereArgs: [id]);
  }

  // --------------------------------------------------------------- orders

  Future<List<Order>> getOrders(int userId, {bool all = false}) async {
    final db = await database;
    final rows = await db.query(
      'orders',
      where: all ? null : 'user_id = ?',
      whereArgs: all ? null : [userId],
      orderBy: 'id DESC',
    );
    final orders = <Order>[];
    for (final row in rows) {
      final order = Order.fromMap(row);
      final itemRows = await db.query('order_items',
          where: 'order_id = ?', whereArgs: [order.id]);
      orders.add(order.copyWith(
        items: itemRows.map(OrderItem.fromMap).toList(),
      ));
    }
    return orders;
  }

  Future<int> createOrder(Order order, List<OrderItem> items) async {
    final db = await database;
    final orderId = await db.insert('orders', order.toMap()..remove('id'));
    for (final item in items) {
      await db.insert('order_items', {
        'order_id': orderId,
        'product_id': item.productId,
        'name': item.name,
        'price': item.price,
        'quantity': item.quantity,
      });
      await db.rawUpdate(
          'UPDATE products SET stock = MAX(stock - ?, 0), sold = sold + ? WHERE id = ?',
          [item.quantity, item.quantity, item.productId]);
    }
    return orderId;
  }

  Future<void> updateOrderStatus(int orderId, String status) async {
    final db = await database;
    await db.update('orders', {'status': status},
        where: 'id = ?', whereArgs: [orderId]);
  }

  // ------------------------------------------------------------ reminders

  Future<List<Reminder>> getReminders(int userId) async {
    final db = await database;
    final rows = await db.query('reminders',
        where: 'user_id = ?', whereArgs: [userId], orderBy: 'time ASC');
    return rows.map(Reminder.fromMap).toList();
  }

  Future<int> insertReminder(Reminder reminder) async {
    final db = await database;
    return db.insert('reminders', reminder.toMap()..remove('id'));
  }

  Future<void> updateReminder(Reminder reminder) async {
    final db = await database;
    await db.update('reminders', reminder.toMap()..remove('id'),
        where: 'id = ?', whereArgs: [reminder.id]);
  }

  Future<void> deleteReminder(int id) async {
    final db = await database;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }

  // -------------------------------------------------------- notifications

  Future<List<AppNotification>> getNotifications(int userId) async {
    final db = await database;
    final rows = await db.query('notifications',
        where: 'user_id = ?', whereArgs: [userId], orderBy: 'id DESC');
    return rows.map(AppNotification.fromMap).toList();
  }

  Future<void> insertNotification(AppNotification notification) async {
    final db = await database;
    await db.insert('notifications', notification.toMap()..remove('id'));
  }

  Future<void> markNotificationRead(int id, bool read) async {
    final db = await database;
    await db.update('notifications', {'is_read': read ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markAllNotificationsRead(int userId) async {
    final db = await database;
    await db.update('notifications', {'is_read': 1},
        where: 'user_id = ?', whereArgs: [userId]);
  }

  // ---------------------------------------------------------------- cards

  Future<List<PaymentCard>> getCards(int userId) async {
    final db = await database;
    final rows = await db.query('cards',
        where: 'user_id = ?', whereArgs: [userId], orderBy: 'id DESC');
    return rows.map(PaymentCard.fromMap).toList();
  }

  Future<int> insertCard(PaymentCard card) async {
    final db = await database;
    if (card.isDefault) {
      await db.update('cards', {'is_default': 0},
          where: 'user_id = ?', whereArgs: [card.userId]);
    }
    return db.insert('cards', card.toMap()..remove('id'));
  }

  Future<void> deleteCard(int id) async {
    final db = await database;
    await db.delete('cards', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setDefaultCard(int userId, int id) async {
    final db = await database;
    await db.update('cards', {'is_default': 0},
        where: 'user_id = ?', whereArgs: [userId]);
    await db.update('cards', {'is_default': 1},
        where: 'id = ?', whereArgs: [id]);
  }
}
