import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:kioskhome/models/notification.dart';
import 'package:kioskhome/repository/notification_repository.dart';
import 'package:kioskhome/services/notification_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import 'package:kioskhome/services/db_helper.dart';
import 'package:kioskhome/models/receipt.dart';

final String? apiUrl = dotenv.env['API_URL'];

class ReceiptRepository {
  // Singleton pattern để tránh multiple instances
  static final ReceiptRepository _instance = ReceiptRepository._internal();
  factory ReceiptRepository() => _instance;
  ReceiptRepository._internal();

  // Lazy initialization với null safety
  DBHelper? _databaseHelper;
  NotificationRepository? _notificationRepo;

  // Safe getters
  DBHelper get databaseHelper {
    _databaseHelper ??= DBHelper.instance;
    return _databaseHelper!;
  }

  NotificationRepository get notificationRepo {
    _notificationRepo ??= NotificationRepository();
    return _notificationRepo!;
  }

  // Enhanced database getter với retry logic
  Future<Database> get _database async {
    try {
      return await databaseHelper.database;
    } catch (e) {
      print('❌ Database access error: $e');
      // Retry một lần với new instance
      try {
        _databaseHelper = DBHelper.instance;
        return await databaseHelper.database;
      } catch (retryError) {
        print('❌ Database retry failed: $retryError');
        throw Exception('Database initialization failed: $retryError');
      }
    }
  }

  // Enhanced insert receipt items với validation
  Future<int> _insertReceiptItems(
    Transaction txn,
    String receiptId,
    List<ReceiptItem> items,
  ) async {
    try {
      if (items.isEmpty) {
        print('⚠️ No items to insert for receipt $receiptId');
        return 0;
      }

      int successCount = 0;
      for (final item in items) {
        // Validate item data
        if (!_isValidReceiptItem(item)) {
          print('⚠️ Invalid receipt item skipped: ${item.toString()}');
          continue;
        }

        await txn.insert('receipt_items', {
          'receiptId': receiptId,
          'barcode': item.barcode,
          'quantity': item.quantity,
          'price': item.price,
        }, conflictAlgorithm: ConflictAlgorithm.replace);

        successCount++;
      }

      print(
        '✅ Successfully inserted $successCount/${items.length} items for receipt $receiptId',
      );
      return successCount;
    } catch (e) {
      print('❌ Error inserting receipt items: $e');
      rethrow;
    }
  }

  // Validate receipt item
  bool _isValidReceiptItem(ReceiptItem item) {
    return item.barcode.isNotEmpty && item.quantity > 0 && item.price >= 0;
  }

  // Enhanced getAllReceiptsWithItems với better error handling
  Future<List<Receipt>> getAllReceiptsWithItems() async {
    try {
      final db = await _database;
      final hasInternet = await checkInternet();

      // 1. Lấy receipts và items từ local DB
      final receiptMaps = await db.query('receipts', orderBy: 'id DESC');
      final itemMaps = await db.query('receipt_items');

      final Map<int, List<ReceiptItem>> itemsByReceiptId = {};
      for (final itemMap in itemMaps) {
        try {
          final item = ReceiptItem.fromMap(itemMap);
          itemsByReceiptId
              .putIfAbsent(int.parse(item.receiptId), () => [])
              .add(item);
        } catch (e) {
          print('⚠️ Error parsing receipt item: $e');
          continue;
        }
      }

      final localReceipts =
          receiptMaps
              .map((map) {
                try {
                  final receipt = Receipt.fromMap(map);
                  final items = itemsByReceiptId[receipt.id] ?? [];
                  return receipt.copyWith(items: items);
                } catch (e) {
                  print('⚠️ Error parsing receipt: $e');
                  return null;
                }
              })
              .where((receipt) => receipt != null)
              .cast<Receipt>()
              .toList();

      // 2. Nếu không có internet → trả về local data
      if (!hasInternet) {
        print(
          '📱 No internet - returning ${localReceipts.length} local receipts',
        );
        return localReceipts;
      }

      // 3. Lấy receipts từ API với timeout
      try {
        print('🌐 Fetching online receipts...');
        final response = await http
            .get(
              Uri.parse('$apiUrl/receipts/show'),
              headers: {'Content-Type': 'application/json'},
            )
            .timeout(
              const Duration(seconds: 10),
              onTimeout: () {
                throw TimeoutException(
                  'API request timeout',
                  const Duration(seconds: 10),
                );
              },
            );

        if (response.statusCode == 200) {
          final List<dynamic> data = jsonDecode(response.body);
          final onlineReceipts =
              data
                  .map((json) {
                    try {
                      return Receipt.fromJson(json);
                    } catch (e) {
                      print('⚠️ Error parsing online receipt: $e');
                      return null;
                    }
                  })
                  .where((receipt) => receipt != null)
                  .cast<Receipt>()
                  .toList();

          // Merge logic
          final onlineIds = onlineReceipts.map((e) => e.serverId).toSet();
          final filteredLocal =
              localReceipts.where((local) {
                return local.isSynced != true ||
                    !onlineIds.contains(local.serverId);
              }).toList();

          final allReceipts = [...filteredLocal, ...onlineReceipts];
          print(
            '✅ Retrieved ${allReceipts.length} total receipts (${localReceipts.length} local + ${onlineReceipts.length} online)',
          );

          return allReceipts;
        } else {
          print('❌ API error: ${response.statusCode} - ${response.body}');
        }
      } on TimeoutException catch (e) {
        print('⏱️ API timeout: $e');
      } catch (e) {
        print('❌ Exception fetching online receipts: $e');
      }

      return localReceipts;
    } catch (e) {
      print('❌ Error in getAllReceiptsWithItems: $e');
      // Fallback: try to return empty list or cached data
      return [];
    }
  }

  // Enhanced insertOrUpdateReceipt
  Future<void> insertOrUpdateReceipt(
    Receipt receipt, {
    bool isSynced = true,
  }) async {
    try {
      final db = await _database;

      final receiptMap = receipt.toMap();
      receiptMap['isSynced'] = isSynced ? 1 : 0;
      receiptMap['updatedAt'] = DateTime.now().millisecondsSinceEpoch;

      final count = await db.update(
        'receipts',
        receiptMap,
        where: 'serverId = ?',
        whereArgs: [receipt.serverId],
      );

      if (count == 0) {
        receiptMap['createdAt'] = DateTime.now().millisecondsSinceEpoch;
        await db.insert('receipts', receiptMap);
        print('✅ Inserted new receipt: ${receipt.serverId}');
      } else {
        print('✅ Updated existing receipt: ${receipt.serverId}');
      }
    } catch (e) {
      print('❌ Error in insertOrUpdateReceipt: $e');
      rethrow;
    }
  }

  // Enhanced internet check với retry
  Future<bool> checkInternet() async {
    try {
      final result = await InternetAddress.lookup(
        'google.com',
      ).timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } on SocketException catch (_) {
      return false;
    } on TimeoutException catch (_) {
      return false;
    } catch (e) {
      print('⚠️ Internet check error: $e');
      return false;
    }
  }

  // Enhanced createReceipt với comprehensive error handling
  Future<String> createReceipt(Receipt receipt) async {
    try {
      final db = await _database;
      String receiptId = '';
      final hasInternet = await checkInternet();
      bool synced = false;

      // Validate receipt data first
      if (!_isValidReceipt(receipt)) {
        throw Exception('Invalid receipt data');
      }

      // Nếu có internet, thử sync với server
      if (hasInternet) {
        try {
          print('🌐 Attempting to sync receipt with server...');
          final response = await http
              .post(
                Uri.parse('$apiUrl/receipts/create'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode(receipt.toJson()),
              )
              .timeout(const Duration(seconds: 15));

          if (response.statusCode == 200) {
            final responseData = jsonDecode(response.body);
            if (responseData['_id'] != null) {
              receipt = receipt.copyWith(serverId: responseData['_id']);
              synced = true;
              print('✅ Receipt synced with server: ${responseData['_id']}');
            }
          } else {
            print('⚠️ Server sync failed: ${response.statusCode}');
          }
        } on TimeoutException catch (e) {
          print('⏱️ Server sync timeout: $e');
        } catch (e) {
          print('❌ Server sync error: $e');
        }
      }

      // Luôn lưu vào local database
      receiptId = await db.transaction<String>((txn) async {
        // Insert main receipt
        final id = await txn.insert('receipts', {
          ...receipt.toMap(),
          'isSynced': synced ? 1 : 0,
          'serverId': receipt.serverId,
          'createdAt': DateTime.now().millisecondsSinceEpoch,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        });

        // Insert receipt items
        final insertedItems = await _insertReceiptItems(
          txn,
          id.toString(),
          receipt.items,
        );
        if (insertedItems != receipt.items.length) {
          print('⚠️ Not all items were inserted successfully');
        }

        // Update inventory và tạo notifications
        await _processInventoryUpdates(txn, receipt.items);

        return id.toString();
      });

      // Ghi notification
      await _createReceiptNotification(receiptId, receipt);

      print('✅ Receipt created successfully: $receiptId (synced: $synced)');
      return receiptId;
    } catch (e) {
      print('❌ Error creating receipt: $e');
      rethrow;
    }
  }

  // Validate receipt data
  bool _isValidReceipt(Receipt receipt) {
    return receipt.customerName.isNotEmpty &&
        receipt.items.isNotEmpty &&
        receipt.items.every((item) => _isValidReceiptItem(item));
  }

  // Process inventory updates with better error handling
  Future<void> _processInventoryUpdates(
    Transaction txn,
    List<ReceiptItem> items,
  ) async {
    for (final item in items) {
      try {
        final productResult = await txn.query(
          'products',
          where: 'productBarcode = ?',
          whereArgs: [item.barcode],
          limit: 1,
        );

        if (productResult.isEmpty) {
          print('⚠️ Product not found: ${item.barcode}');
          continue;
        }

        final currentStock = productResult.first['productStock'] as int;
        final newStock = currentStock - item.quantity;

        if (newStock < 0) {
          // Show warning but don't block the transaction
          await NotificationService.showNotification(
            title: 'Cảnh báo tồn kho!',
            body:
                'Sản phẩm ${productResult.first['productName']} không đủ hàng (cần ${item.quantity}, còn $currentStock).',
          );
          print(
            '⚠️ Insufficient stock for ${item.barcode}: need ${item.quantity}, have $currentStock',
          );
          // Continue with negative stock or skip update based on business logic
        }

        // Update stock
        await txn.update(
          'products',
          {
            'productStock': newStock,
            'updatedAt': DateTime.now().millisecondsSinceEpoch,
          },
          where: 'productBarcode = ?',
          whereArgs: [item.barcode],
        );

        // Create low stock notification
        if (newStock <= 2 && newStock >= 0) {
          await notificationRepo.addNotificationWithDb(
            txn,
            Notification(
              title: 'Cảnh báo tồn kho thấp!',
              body:
                  'Sản phẩm "${productResult.first['productName']}" chỉ còn $newStock cái. Vui lòng bổ sung.',
              timestamp: DateTime.now(),
              type: 'warning',
              isRead: false,
            ),
          );
        }
      } catch (e) {
        print('❌ Error processing inventory for ${item.barcode}: $e');
        // Continue with other items instead of failing entire transaction
      }
    }
  }

  // Create receipt notification
  Future<void> _createReceiptNotification(
    String receiptId,
    Receipt receipt,
  ) async {
    try {
      await notificationRepo.addNotification(
        Notification(
          title: 'Hóa đơn đã được tạo',
          body:
              'Hóa đơn #$receiptId của ${receipt.customerName} với tổng tiền ${receipt.totalAmount}₫ đã được ghi nhận.',
          timestamp: DateTime.now(),
          type: 'info',
          isRead: false,
        ),
      );
    } catch (e) {
      print('❌ Error creating receipt notification: $e');
    }
  }

  // Enhanced updateReceipt
  Future<void> updateReceipt(Receipt receipt) async {
    try {
      final db = await _database;
      await db.transaction((txn) async {
        await txn.update(
          'receipts',
          {
            ...receipt.toMap(),
            'updatedAt': DateTime.now().millisecondsSinceEpoch,
          },
          where: 'id = ?',
          whereArgs: [receipt.id],
        );

        await txn.delete(
          'receipt_items',
          where: 'receiptId = ?',
          whereArgs: [receipt.id],
        );

        await _insertReceiptItems(txn, receipt.id.toString(), receipt.items);
      });

      print('✅ Receipt updated successfully: ${receipt.id}');
    } catch (e) {
      print('❌ Error updating receipt: $e');
      rethrow;
    }
  }

  // Enhanced deleteReceipt
  Future<int> deleteReceipt(int id) async {
    try {
      final db = await _database;
      return await db.transaction<int>((txn) async {
        final itemsDeleted = await txn.delete(
          'receipt_items',
          where: 'receiptId = ?',
          whereArgs: [id],
        );

        final receiptsDeleted = await txn.delete(
          'receipts',
          where: 'id = ?',
          whereArgs: [id],
        );

        print(
          '✅ Receipt deleted: $id (items: $itemsDeleted, receipt: $receiptsDeleted)',
        );
        return receiptsDeleted;
      });
    } catch (e) {
      print('❌ Error deleting receipt: $e');
      rethrow;
    }
  }

  // Initialize repository (call in app startup)
  Future<void> initialize() async {
    try {
      print('🚀 Initializing ReceiptRepository...');
      await _database; // Initialize database
      print('✅ ReceiptRepository initialized successfully');
    } catch (e) {
      print('❌ ReceiptRepository initialization failed: $e');
      rethrow;
    }
  }

  // Dispose resources
  Future<void> dispose() async {
    try {
      await databaseHelper.close();
      _databaseHelper = null;
      _notificationRepo = null;
      print('✅ ReceiptRepository disposed successfully');
    } catch (e) {
      print('❌ Error disposing ReceiptRepository: $e');
    }
  }
}
