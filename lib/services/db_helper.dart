// services/db_helper.dart
import 'package:kioskhome/models/customer.dart';
import 'package:kioskhome/models/user.dart';
import 'package:sqflite/sqflite.dart';
import 'package:kioskhome/models/notification.dart';
import 'package:path/path.dart';
import 'dart:convert'; // Import để xử lý jsonEncode/jsonDecode
import '../models/receipt.dart';
import '../models/product.dart'; // Đảm bảo đường dẫn đúng
import 'package:kioskhome/repository/notification_repository.dart';

class DBHelper {
  DBHelper() {}
  static const _databaseName = 'pos_app.db';
  static const _databaseVersion = 15;

  static Database? _db;

  // Table names
  static const tableProducts = 'products';
  static const tableReceipts = 'receipts';
  static const tableReceiptItems = 'receipt_items';
  static const tableCustomers = 'customers';
  static const tableNotifications = 'notifications';
  // Common columns
  static const columnId = 'id';
  static const columnStoreId = 'storeId';
  static const columnCreatedAt = 'createdAt';
  static const columnUpdatedAt = 'updatedAt';

  // Product columns

  static const columnProductName = 'productName';
  static const columnProductBarcode = 'productBarcode';
  static const columnProductStock = 'productStock';
  static const columnProductPrice = 'productPrice';
  static const columnProductCatalog = 'productCatalog';
  static const columnProductImage = 'productImage';

  // Receipt columns
  static const columnCustomerId = 'customerId';
  static const columnCustomerName = 'customerName';
  static const columnDate = 'date';
  static const columnDiscountAmount = 'discountAmount';
  static const columnFinalAmount = 'finalAmount';
  static const columnBackCash = 'backCash';
  // Receipt item columns
  static const columnBarcode = 'barcode';
  static const columnQuantity = 'quantity';
  static const columnPrice = 'price';
  static const columnReceiptId = 'receiptId';

  // Customer columns
  // Columns
  static const columnOnlineId = 'onlineId'; // MongoDB _id
  static const columnCustomerPhone =
      'customerPhone'; // map với customerTelephone
  static const columnCustomerDebt = 'customerDebt';
  static const columnCustomerHistory = 'customerHistory';
  static const columnCustomerPoint = 'customerPoint';
  static const columnIsSynced = 'isSynced';

  // Noti columns
  static const columnNotificationTitle = 'title';
  static const columnNotificationBody = 'body';
  static const columnNotificationTimestamp = 'timestamp';
  static const columnNotificationType = 'type';
  static const columnNotificationIsRead = 'isRead';
  // Singleton pattern
  DBHelper._privateConstructor() {
    //thêm hàm khởi tạo private 08.08.2025
    // Khởi tạo database khi instance được tạo
    _initDatabase();
  }
  static final DBHelper instance = DBHelper._privateConstructor();

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableProducts (
        _id TEXT PRIMARY KEY,
        serverId TEXT, -- Dùng để đồng bộ với MongoDB
        isSynced INTEGER DEFAULT 1,
        $columnProductName TEXT NOT NULL,
        $columnProductBarcode TEXT UNIQUE NOT NULL,
        $columnProductStock INTEGER DEFAULT 0,
        $columnProductPrice REAL NOT NULL,
        $columnProductCatalog TEXT,
        $columnProductImage TEXT,
        $columnStoreId TEXT,
        $columnCreatedAt TEXT DEFAULT CURRENT_TIMESTAMP,
        $columnUpdatedAt TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableCustomers (
        $columnId INTEGER PRIMARY KEY AUTOINCREMENT, 
        $columnOnlineId TEXT,                       
        $columnCustomerName TEXT,
        $columnCustomerPhone TEXT,
        $columnStoreId TEXT,
        $columnCustomerDebt REAL DEFAULT 0,
        $columnCustomerHistory TEXT,
        $columnCustomerPoint INTEGER DEFAULT 0,
        $columnCreatedAt TEXT,
        $columnUpdatedAt TEXT,
        $columnIsSynced INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableReceipts (
        $columnId TEXT PRIMARY KEY,
        customerId INTEGER,
        serverId TEXT,
        isSynced INTEGER DEFAULT 1,
        $columnCustomerName TEXT NOT NULL,
        $columnCustomerPhone TEXT,
        $columnDate TEXT NOT NULL,
        $columnDiscountAmount REAL NOT NULL,
        $columnFinalAmount REAL NOT NULL,
        $columnBackCash REAL DEFAULT 0,
        $columnStoreId TEXT,
        $columnCreatedAt TEXT DEFAULT CURRENT_TIMESTAMP,
        $columnUpdatedAt TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (customerId) REFERENCES $tableCustomers($columnId) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableReceiptItems (
        $columnId TEXT PRIMARY KEY,
        $columnBarcode TEXT NOT NULL,
        $columnQuantity INTEGER NOT NULL DEFAULT 1,
        $columnPrice REAL NOT NULL DEFAULT 0,
        $columnReceiptId TEXT NOT NULL,
        FOREIGN KEY ($columnReceiptId) REFERENCES $tableReceipts($columnId) ON DELETE CASCADE,
        FOREIGN KEY ($columnBarcode) REFERENCES $tableProducts($columnProductBarcode)
      )
    ''');
    await db.execute('''
  CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    username TEXT UNIQUE NOT NULL,
    password TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'staff',
    $columnStoreId TEXT,
    created_at TEXT DEFAULT CURRENT_TIMESTAMP
  )
''');

    //table notification
    await db.execute('''
  CREATE TABLE $tableNotifications (
    $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
    $columnNotificationTitle TEXT NOT NULL,
    $columnNotificationBody TEXT NOT NULL,
    $columnNotificationTimestamp TEXT NOT NULL,
    $columnNotificationType TEXT NOT NULL , 
    $columnNotificationIsRead INTEGER NOT NULL DEFAULT 0
  )
''');
    await db.insert('users', {
      'username': 'testuser',
      'password': '123456', // Lưu password thẳng đây, thực tế nên hash
    });
    await db.insert('users', {
      'username': 'tuananh',
      'password': '1234', // Lưu password thẳng đây, thực tế nên hash
      'role': 'admin',
    });
    // Indexes

    await db.execute(
      'CREATE INDEX idx_product_barcode ON $tableProducts($columnProductBarcode)',
    );
    await db.execute(
      'CREATE INDEX idx_receipt_items_receipt ON $tableReceiptItems($columnReceiptId)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 15) {
      // Customers
      await db.execute(
        "ALTER TABLE $tableCustomers ADD COLUMN $columnOnlineId TEXT",
      );
      await db.execute(
        "ALTER TABLE $tableCustomers ADD COLUMN $columnCustomerDebt REAL DEFAULT 0",
      );
      await db.execute(
        "ALTER TABLE $tableCustomers ADD COLUMN $columnCustomerHistory TEXT",
      );
      await db.execute(
        "ALTER TABLE $tableCustomers ADD COLUMN $columnCustomerPoint INTEGER DEFAULT 0",
      );
      await db.execute(
        "ALTER TABLE $tableCustomers ADD COLUMN $columnIsSynced INTEGER DEFAULT 0",
      );

      // Receipts
      await db.execute(
        "ALTER TABLE $tableReceipts ADD COLUMN $columnCustomerPhone TEXT",
      );
      await db.execute(
        "ALTER TABLE $tableReceipts ADD COLUMN $columnBackCash REAL DEFAULT 0",
      );
      await db.execute(
        "ALTER TABLE $tableReceipts ADD COLUMN $columnIsSynced INTEGER DEFAULT 1",
      );
      await db.execute("ALTER TABLE $tableReceipts ADD COLUMN serverId TEXT");
      await db.execute(
        "ALTER TABLE $tableReceipts ADD COLUMN $columnCustomerName TEXT NOT NULL",
      );
    }
  }

  Future<void> deleteDatabaseFile() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'pos_app.db'); // tên db bạn đang dùng
    await deleteDatabase(path);
  }

  // ========== PRODUCT OPERATIONS (Cập nhật để dùng Product Model) ==========

  // Thêm sản phẩm mới
  Future<int> insertProduct(Product product) async {
    final db = await database;
    // Sử dụng ConflictAlgorithm.replace để nếu có trùng barcode, sẽ thay thế bản ghi cũ
    return await db.insert(
      tableProducts,
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Lấy tất cả sản phẩm
  Future<List<Product>> getAllProducts() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(tableProducts);
    return List.generate(maps.length, (i) {
      return Product.fromMap(maps[i]);
    });
  }

  // Cập nhật sản phẩm
  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update(
      tableProducts,
      product.toMap(),
      where: '$columnId = ?',
      whereArgs: [product.id],
      conflictAlgorithm: ConflictAlgorithm.replace, // Đảm bảo cập nhật thay thế
    );
  }

  Future<void> insertOrUpdateProduct(
    Product product, {
    bool isSynced = true,
  }) async {
    final db = await database;

    // Chuyển Product thành map
    final productMap = product.toMap();
    productMap['isSynced'] = isSynced ? 1 : 0;

    // Cố gắng UPDATE trước, nếu không có thì INSERT
    final count = await db.update(
      'products',
      productMap,
      where: '_id = ?', // sử dụng _id đồng bộ với MongoDB ID
      whereArgs: [product.id],
    );

    if (count == 0) {
      // Nếu chưa tồn tại thì insert
      await db.insert('products', productMap);
    }
  }

  // Xóa sản phẩm theo ID
  Future<int> deleteProduct(String id) async {
    final db = await database;
    return await db.delete(
      tableProducts,
      where: '$columnId = ?',
      whereArgs: [id],
    );
  }

  Future<void> markProductAsDeleted(String id) async {
    final db = await database;
    await db.update(
      'products',
      {'isDeleted': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Product>> getDeletedProducts() async {
    final db = await database;
    final maps = await db.query('products', where: 'isDeleted = 1');
    return maps.map((m) => Product.fromMap(m)).toList();
  }

  // Phương thức hiện có để lấy sản phẩm theo barcode (không thay đổi)
  Future<Product?> getProductByBarcode(String barcode) async {
    final db = await database;
    final results = await db.query(
      tableProducts,
      where: '$columnProductBarcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    return results.isNotEmpty ? Product.fromMap(results.first) : null;
  }

  // Phương thức hiện có để cập nhật tồn kho (không thay đổi)
  Future<int> updateProductStock(String barcode, int newStock) async {
    final db = await database;
    return await db.update(
      tableProducts,
      {
        columnProductStock: newStock,
        columnUpdatedAt: DateTime.now().toIso8601String(),
      },
      where: '$columnProductBarcode = ?',
      whereArgs: [barcode],
    );
  }

  Future<void> clearAllProducts() async {
    final db = await database; // Mở hoặc lấy DB đã mở
    await db.delete('products'); // 'products' là tên bảng
  }

  // ========== RECEIPT OPERATIONS (Không thay đổi) ==========

  Future<int> createReceipt(Map<String, dynamic> receipt) async {
    final db = await database;
    return await db.insert(tableReceipts, receipt);
  }

  Future<int> addReceiptItem(int receiptId, Map<String, dynamic> item) async {
    final db = await database;
    item[columnReceiptId] = receiptId;
    return await db.insert(tableReceiptItems, item);
  }

  Future<int> insertReceiptWithItems(Receipt receipt) async {
    final db = await database;
    final lowStockNotifications = <Notification>[];

    final receiptId = await db.transaction((txn) async {
      final receiptId = await txn.insert(tableReceipts, receipt.toMap());

      for (var item in receipt.items) {
        await txn.insert(tableReceiptItems, {
          'barcode': item.barcode,
          'quantity': item.quantity,
          'price': item.price,
          'receiptId': receiptId,
        });

        final productResult = await txn.query(
          tableProducts,
          where: '$columnProductBarcode = ?',
          whereArgs: [item.barcode],
          limit: 1,
        );

        if (productResult.isNotEmpty) {
          final existingProduct = Product.fromMap(productResult.first);
          final newStock = existingProduct.productStock - item.quantity;

          await txn.update(
            tableProducts,
            {
              columnProductStock: newStock,
              columnUpdatedAt: DateTime.now().toIso8601String(),
            },
            where: '$columnProductBarcode = ?',
            whereArgs: [item.barcode],
          );

          if (newStock <= 10) {
            lowStockNotifications.add(
              Notification(
                title: 'Cảnh báo tồn kho thấp!',
                body:
                    'Sản phẩm "${existingProduct.productName}" chỉ còn $newStock cái. Vui lòng bổ sung.',
                timestamp: DateTime.now(),
                type: 'warning',
                isRead: false,
              ),
            );
          }
        }
      }

      return receiptId;
    });

    // ✅ Dùng lại cùng db đã mở trước đó — không tạo connection mới
    final notificationRepo = NotificationRepository();
    for (var noti in lowStockNotifications) {
      await notificationRepo.addNotificationWithDb(db, noti);
    }

    return receiptId;
  }

  Future<List<Map<String, dynamic>>> getReceiptWithItems(int receiptId) async {
    final db = await database;

    // Lấy thông tin hóa đơn
    final receipt = await db.query(
      tableReceipts,
      where: '$columnId = ?',
      whereArgs: [receiptId],
      limit: 1,
    );

    if (receipt.isEmpty) return [];

    // Lấy các items của hóa đơn
    final items = await db.query(
      tableReceiptItems,
      where: '$columnReceiptId = ?',
      whereArgs: [receiptId],
    );

    return [
      {'receipt': receipt.first, 'items': items},
    ];
  }

  Future<List<Receipt>> getAllReceiptsWithItems() async {
    final db = await database;

    final receiptsData = await db.query('receipts', orderBy: 'date DESC');
    final receipts = <Receipt>[];

    for (final map in receiptsData) {
      final receipt = Receipt.fromMap(map);

      final itemsData = await db.query(
        'receipt_items',
        where: 'receiptId = ?',
        whereArgs: [receipt.id],
      );

      final items =
          itemsData.map((itemMap) => ReceiptItem.fromMap(itemMap)).toList();
      receipts.add(receipt.copyWith(items: items));
    }

    return receipts;
  }

  /////////////////////////// customer
  Future<int> insertCustomer(Customer customer) async {
    final db = await database;
    return await db.insert(tableCustomers, customer.toMap());
  }

  Future<List<Customer>> getAllCustomers() async {
    final db = await database;
    final maps = await db.query(tableCustomers);
    return maps.map((e) => Customer.fromMap(e)).toList();
  }

  Future<int> getUniqueCustomerCount(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db!.rawQuery(
      '''
      SELECT COUNT(DISTINCT customerId)
      FROM $tableReceipts
      WHERE date >= ? AND date < ?
    ''',
      [
        startDate.millisecondsSinceEpoch,
        endDate.add(const Duration(days: 1)).millisecondsSinceEpoch,
      ],
    );
    // SQLite trả về kết quả trong cột đầu tiên của hàng đầu tiên
    return maps.first.values.first as int;
  }

  Future<List<Map<String, dynamic>>> getCustomersWithReceipts() async {
    final db =
        await database; // Ensure 'database' is your getter for the Db instance

    final List<Map<String, dynamic>> maps = await db!.rawQuery('''
      SELECT DISTINCT c.id, c.name, c.phone, c.createdAt
      FROM $tableCustomers c
      JOIN $tableReceipts r ON c.id = r.customerId
      ORDER BY c.name ASC;
    ''');

    return maps;
  }

  Future<List<Map<String, dynamic>>> getAllCustomersWithReceipts() async {
    final db = await database;

    final List<Map<String, dynamic>> maps = await db!.rawQuery('''
    SELECT
      c.id AS customer_id,
      c.name AS customer_name,
      c.phone AS customer_phone,
      c.createdAt AS customer_createdAt,
      r.id AS receipt_id,
      r.date AS receipt_date,
      ri.id AS item_id,
      ri.barcode AS item_barcode,
      ri.quantity AS item_quantity,
      ri.price AS item_price
    FROM $tableCustomers c
    LEFT JOIN $tableReceipts r ON c.id = r.customerId
    LEFT JOIN $tableReceiptItems ri ON r.id = ri.receiptId
    ORDER BY c.name ASC, r.date DESC;
  ''');

    return maps;
  }

  //========================          User authentication           ==============================================
  Future<int> insertUser(User user) async {
    final db = await database;
    return await db.insert(
      'users',
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Login User
  Future<User?> authenticateUser(String username, String password) async {
    final db = await database;
    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
      limit: 1,
    );
    if (result.isNotEmpty) {
      return User.fromMap(result.first);
    }
    return null;
  }

  //============= notification ================================================
  // Thêm thông báo mới
  Future<int> insertNotification(Notification notification) async {
    final db = await database;
    return await db.insert(tableNotifications, notification.toMap());
  }

  // Lấy tất cả thông báo, sắp xếp theo thời gian mới nhất trước
  Future<List<Notification>> getAllNotifications() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableNotifications,
      orderBy:
          '$columnNotificationTimestamp DESC', // Sắp xếp từ mới nhất đến cũ nhất
    );
    print('Loaded notifications count: ${maps.length}');
    return maps.map((map) => Notification.fromMap(map)).toList();
  }

  // Cập nhật trạng thái đọc của thông báo
  Future<int> updateNotificationReadStatus(int id, bool isRead) async {
    final db = await database;
    return await db.update(
      tableNotifications,
      {columnNotificationIsRead: isRead ? 1 : 0},
      where: '$columnId = ?',
      whereArgs: [id],
    );
  }

  // Xóa thông báo
  Future<int> deleteNotification(int id) async {
    final db = await database;
    return await db.delete(
      tableNotifications,
      where: '$columnId = ?',
      whereArgs: [id],
    );
  }

  // ============================
  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }
}
