import 'dart:convert';
import 'dart:io';

import 'package:kioskhome/models/notification.dart';
import 'package:kioskhome/models/receipt.dart';
import 'package:kioskhome/repository/notification_repository.dart';
import 'package:kioskhome/services/db_helper.dart';
import 'package:kioskhome/models/customer.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';

final String? apiUrl = dotenv.env['API_URL'];

class CustomerRepository {
  final DBHelper _databaseHelper = DBHelper();
  final NotificationRepository _notificationRepo = NotificationRepository();
  bool _isInitialized = false;

  Future<void> initialize() async {
    // Example initialization logic
    await _databaseHelper.database;
    _isInitialized = true;
  }

  Future<bool> checkInternet() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    }
  }

  String? extractOnlineIdFromResponse(String responseBody) {
    try {
      final data = jsonDecode(responseBody);
      if (data is Map<String, dynamic> && data.containsKey('_id')) {
        return data['_id'] as String?;
      }
      return null;
    } catch (e) {
      print('Error parsing response: $e');
      return null;
    }
  }

  Future<void> addReceiptToHistory({
    required String customerOnlineId,
    required Map<String, dynamic> receipt,
  }) async {
    final url = Uri.parse("$apiUrl/customers/addReceipt/$customerOnlineId");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"receipt": receipt}),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        "Failed to add receipt to history: ${response.statusCode}",
      );
    }

    print("✅ Receipt synced to history for $customerOnlineId");
  }

  // Tạo khách hàng mới
  Future<int> createCustomer(Customer customer) async {
    final db = await _databaseHelper.database;

    // Kiểm tra số điện thoại đã tồn tại chưa
    final existing = await db.query(
      'customers',
      where: 'customerPhone = ?',
      whereArgs: [customer.customerPhone],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      // Nếu đã có khách hàng với số điện thoại này, không thêm nữa
      return -1; // hoặc trả về giá trị phù hợp báo trùng
    }
    final notificationRepo = NotificationRepository();
    await notificationRepo.addNotification(
      Notification(
        title: 'Khách hàng mới đã đăng ký',
        body:
            'Khách hàng "${customer.customerName}" (${customer.customerPhone ?? "N/A"}) vừa được thêm vào hệ thống.',
        timestamp: DateTime.now(),
        type: 'info',
        isRead: false,
      ),
    );
    // Nếu chưa có, thêm mới
    final customerId = await db.insert('customers', customer.toMap());
    // Nếu có internet thì sync lên MongoDB
    if (await checkInternet()) {
      try {
        final response = await HttpClient()
            .postUrl(Uri.parse('$apiUrl/customers/create'))
            .then((req) {
              req.headers.contentType = ContentType.json;
              req.write(jsonEncode(customer.toJson()));
              return req.close();
            });

        if (response.statusCode == 200 || response.statusCode == 201) {
          // Đọc ObjectId trả về từ MongoDB
          final body =
              await response.transform(SystemEncoding().decoder).join();
          final onlineId = extractOnlineIdFromResponse(body);

          // Cập nhật lại record offline với onlineId
          await db.update(
            'customers',
            {'onlineId': onlineId, 'isSynced': 1},
            where: 'id = ?',
            whereArgs: [customerId],
          );
        }
      } catch (e) {
        // Nếu lỗi thì vẫn giữ offline, isSynced = 0
        await db.update(
          'customers',
          {'isSynced': 0},
          where: 'id = ?',
          whereArgs: [customerId],
        );
      }
    }

    return customerId;
  }

  Future<int> loadCustomerCount(DateTime _startDate, DateTime _endDate) async {
    final count = await _databaseHelper.getUniqueCustomerCount(
      _startDate,
      _endDate,
    );
    return count;
  }

  Future<List<Receipt>> fetchReceiptsForCustomer(Customer customer) async {
    final db = await DBHelper().database;

    // 1️⃣ Nếu có mạng, ưu tiên fetch từ API
    if (await checkInternet()) {
      try {
        final httpClient = HttpClient();
        final request = await httpClient.getUrl(
          Uri.parse('$apiUrl/receipts/by-customer/${customer.onlineId}'),
        );
        final response = await request.close();

        if (response.statusCode == 200) {
          final body = await response.transform(utf8.decoder).join();
          final List<dynamic> onlineList = jsonDecode(body);

          final receipts =
              onlineList.map((json) => Receipt.fromJson(json)).toList();

          // 🔥 Sync về SQLite
          for (var r in receipts) {
            // Insert receipts
            await db!.insert(
              'receipts',
              r.toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );

            // Insert từng item
            for (var item in r.items) {
              await db.insert('receipt_items', {
                ...item.toMap(),
                'receiptId': r.id, // giữ TEXT đúng với receipts.id
              }, conflictAlgorithm: ConflictAlgorithm.replace);
            }
          }
          return receipts;
        }
      } catch (e) {
        print("❌ Lỗi fetch receipts online: $e");
      }
    }

    // 2️⃣ Fallback offline (SQLite)
    final rawData = await db!.rawQuery(
      '''
  SELECT
    r.id AS receipt_id,
    r.customerId,
    r.serverId,
    r.customerName,
    r.date,
    r.finalAmount,
    ri.id AS item_id,
    ri.barcode AS item_barcode,
    ri.quantity AS item_quantity,
    ri.price AS item_price
  FROM receipts r
  LEFT JOIN receipt_items ri ON r.id = ri.receiptId
  WHERE r.customerId = ? OR r.serverId = ?
  ORDER BY r.date DESC
''',
      [customer.id, customer.onlineId],
    );

    final Map<String, Receipt> receiptsMap = {};

    for (var row in rawData) {
      final receiptId = row['receipt_id']?.toString();
      if (receiptId == null) continue;

      receiptsMap.putIfAbsent(
        receiptId,
        () => Receipt(
          id: receiptId,
          customerId: row['customerId'] as int?,
          customerName: row['customerName'] as String? ?? "",
          date: DateTime.tryParse(row['date'].toString()) ?? DateTime.now(),
          finalAmount: (row['finalAmount'] as num?)?.toDouble() ?? 0,
          items: [],
        ),
      );

      if (row['item_id'] != null) {
        receiptsMap[receiptId]!.items.add(
          ReceiptItem(
            id: row['item_id'] as int?,
            barcode: row['item_barcode'] as String? ?? "",
            quantity: row['item_quantity'] as int? ?? 0,
            price: (row['item_price'] as num?)?.toDouble() ?? 0,
            receiptId: receiptId,
          ),
        );
      }
    }

    return receiptsMap.values.toList();
  }

  Future<List<Customer>> fetchAllCustomersWithReceipts() async {
    final db = await _databaseHelper.database;

    final customerMaps = await db.query('customers');
    final customers = <Customer>[];

    for (var c in customerMaps) {
      final customer = Customer.fromMap(c);

      final receiptMaps = await db.query(
        'receipts',
        where: 'customerId = ?',
        whereArgs: [customer.id],
      );

      final receipts = <Receipt>[];
      for (var r in receiptMaps) {
        final receipt = Receipt.fromMap(r);

        final itemMaps = await db.query(
          'receipt_items',
          where: 'receiptId = ?',
          whereArgs: [receipt.id],
        );
        final items = itemMaps.map((i) => ReceiptItem.fromMap(i)).toList();

        receipts.add(receipt.copyWith(items: items));
      }

      customers.add(customer.copyWith(customerHistory: receipts));
    }

    return customers;
  }

  Future<List<Customer>> getAllCustomers({bool forceOnline = false}) async {
    final db = await _databaseHelper.database;

    // 1️⃣ Load offline trước
    final offlineData = await db.query('customers');
    List<Customer> customers =
        offlineData.map((m) {
          return Customer.fromMap(m);
        }).toList();

    // 2️⃣ Nếu có mạng hoặc forceOnline, fetch từ API
    if (await checkInternet() || forceOnline) {
      print('🟢 Có mạng, fetch online');
      try {
        final httpClient = HttpClient();
        final request = await httpClient.getUrl(
          Uri.parse('$apiUrl/customers/show'),
        );
        final response = await request.close();

        if (response.statusCode == 200) {
          final body = await response.transform(utf8.decoder).join();
          final List<dynamic> onlineList = jsonDecode(body);

          for (var item in onlineList) {
            // Parse receipts từ customerHistory
            final List<Receipt> receipts =
                (item['customerHistory'] is List)
                    ? (item['customerHistory'] as List<dynamic>)
                        .map((r) => Receipt.fromJson(r as Map<String, dynamic>))
                        .toList()
                    : [];

            final onlineCustomer = Customer(
              customerName: item['customerName'],
              customerPhone: item['customerTelephone']?.toString(),
              customerDebt: (item['customerDebt'] ?? 0).toDouble(),
              customerPoint: (item['customerPointCollect'] ?? 0),
              customerHistory: receipts,
              onlineId: item['_id']?.toString(),
              storeId: item['storeId']?.toString(),
              isSynced: true,
              createdAt: item['createdAt']?.toString(),
              updatedAt: item['updatedAt']?.toString(),
            );

            // Sync về SQLite
            final encodedHistory = jsonEncode(
              receipts.map((r) => r.toJson()).toList(),
            );

            final existing = await db.query(
              'customers',
              where: 'onlineId = ?',
              whereArgs: [onlineCustomer.onlineId],
              limit: 1,
            );

            final dataToSave = {
              ...onlineCustomer.toMap(),
              'customerHistory': encodedHistory, // lưu JSON history
            };

            if (existing.isEmpty) {
              await db.insert('customers', dataToSave);
            } else {
              await db.update(
                'customers',
                dataToSave,
                where: 'onlineId = ?',
                whereArgs: [onlineCustomer.onlineId],
              );
            }
          }

          // Cập nhật lại danh sách từ SQLite, parse receipts từ customerHistory
          final updatedOffline = await db.query('customers');
          customers =
              updatedOffline.map((m) {
                final historyJson = m['customerHistory'];
                final List<Receipt> receiptsFromHistory =
                    (historyJson != null)
                        ? (jsonDecode(historyJson as String) as List<dynamic>)
                            .map(
                              (r) =>
                                  Receipt.fromJson(r as Map<String, dynamic>),
                            )
                            .toList()
                        : [];
                final customer = Customer.fromMap(m);
                customer.customerHistory = receiptsFromHistory;
                return customer;
              }).toList();
        }
      } catch (e) {
        print('❌ Lỗi fetch customers từ API: $e');
        // Giữ danh sách offline nếu fetch online lỗi
      }
    }

    return customers;
  }

  Future<Customer> getOrCreateCustomer(String name, String? phone) async {
    final db = await _databaseHelper.database;

    // 1️⃣ Tìm customer trong SQLite
    final result = await db!.query(
      'customers',
      where:
          '(customerPhone = ? OR (customerPhone IS NULL AND ? IS NULL)) AND customerName = ?',
      whereArgs: [phone, phone, name],
      limit: 1,
    );

    if (result.isNotEmpty) {
      final customer = Customer.fromMap(result.first);

      // Nếu đã có onlineId thì return luôn
      if (customer.onlineId != null) return customer;

      // Nếu chưa có onlineId thì thử sync
      final onlineId = await _syncCustomerToServer(customer);
      if (onlineId != null) {
        final updated = customer.copyWith(onlineId: onlineId, isSynced: true);

        await db.update(
          'customers',
          updated.toMap(),
          where: 'id = ?',
          whereArgs: [customer.id],
        );

        return updated;
      }

      return customer;
    }

    // 2️⃣ Nếu chưa có → tạo mới trong SQLite
    final newCustomer = Customer(
      customerName: name,
      customerPhone: phone,
      isSynced: false,
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );

    final localId = await db.insert('customers', newCustomer.toMap());
    var inserted = newCustomer.copyWith(id: localId);

    // 3️⃣ Thử sync lên server
    final onlineId = await _syncCustomerToServer(inserted);
    if (onlineId != null) {
      inserted = inserted.copyWith(onlineId: onlineId, isSynced: true);

      await db.update(
        'customers',
        inserted.toMap(),
        where: 'id = ?',
        whereArgs: [localId],
      );
    }

    // 4️⃣ Tạo notification
    await _notificationRepo.addNotification(
      Notification(
        title: 'Khách hàng mới',
        body: 'Khách hàng "$name" vừa được thêm vào hệ thống.',
        timestamp: DateTime.now(),
        type: 'info',
        isRead: false,
      ),
    );

    return inserted;
  }

  Future<String?> _syncCustomerToServer(Customer customer) async {
    if (!await checkInternet()) return null;

    try {
      final response = await http.post(
        Uri.parse('${apiUrl!}/customers/create'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(customer.toJson()),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return data["_id"]?.toString(); // onlineId từ Mongo
      }
    } catch (e) {
      print("❌ Lỗi sync customer lên server: $e");
    }
    return null;
  }
}
