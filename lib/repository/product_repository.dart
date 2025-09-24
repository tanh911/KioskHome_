import 'dart:convert';
import 'dart:io';

import 'package:kioskhome/models/notification.dart';
import 'package:kioskhome/models/product.dart';
import 'package:kioskhome/repository/notification_repository.dart';
import 'package:kioskhome/services/db_helper.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';

final String? apiUrl = dotenv.env['API_URL'];

class ProductRepository {
  final DBHelper _databaseHelper = DBHelper();
  final NotificationRepository _notificationRepository =
      NotificationRepository();

  /// Kiểm tra Internet
  Future<bool> checkInternet() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    }
  }

  Future<void> insertOrUpdateProduct(
    Product product, {
    bool isSynced = true,
  }) async {
    final db = await DBHelper.instance.database;

    final productMap = product.toMap();
    productMap['isSynced'] = isSynced ? 1 : 0;

    final count = await db.update(
      'products',
      productMap,
      where: 'serverId = ?',
      whereArgs: [product.serverId],
    );

    if (count == 0) {
      await db.insert(
        'products',
        productMap,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  /// Lấy sản phẩm theo barcode từ local DB
  Future<Product?> fetchProductByBarcode(String barcode) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'products',
      where: 'productBarcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return Product.fromMap(result.first);
  }

  /// Lấy toàn bộ sản phẩm (ưu tiên local, sync nếu có mạng)
  Future<List<Product>> fetchProducts() async {
    final db = await _databaseHelper.database;
    final hasInternet = await checkInternet();

    // Lấy local
    final localProductsMaps = await db.query('products');
    final localProducts = localProductsMaps
        .map((e) => Product.fromMap(e))
        .toList();

    if (!hasInternet) return localProducts;

    try {
      final response = await http.get(Uri.parse('$apiUrl/products/show'));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        final onlineProducts = data
            .map((json) => Product.fromJson(json))
            .toList();

        // Cập nhật lại local DB với dữ liệu online
        await db.transaction((txn) async {
          await txn.delete('products');
          for (final p in onlineProducts) {
            await txn.insert(
              'products',
              p.toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        });

        return onlineProducts;
      } else {
        print('❌ Lỗi khi fetch online products: ${response.body}');
      }
    } catch (e) {
      print('❌ Exception khi fetch products online: $e');
    }

    return localProducts;
  }

  /// Lọc sản phẩm từ local
  Future<List<Product>> fetchProductsFilter() async {
    final db = await _databaseHelper.database;
    final maps = await db.query('products');
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  /// Lấy sản phẩm tồn kho thấp
  Future<List<Product>> getLowStockProducts(int threshold) async {
    final db = await _databaseHelper.database;
    final result = await db.query(
      'products',
      where: 'productStock < ?',
      whereArgs: [threshold],
    );
    return result.map((e) => Product.fromMap(e)).toList();
  }

  /// Lấy sản phẩm bán chạy nhất từ local
  Future<List<Map<String, dynamic>>> getTopSellingProducts({
    int limit = 5,
  }) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT 
        p.productName,
        p.productBarcode,
        SUM(ri.quantity) AS totalSold
      FROM receipt_items ri
      JOIN products p ON p.productBarcode = ri.barcode
      GROUP BY ri.barcode
      ORDER BY totalSold DESC
      LIMIT ?
      ''',
      [limit],
    );

    return result;
  }

  /// Cập nhật tồn kho và kiểm tra cảnh báo
  Future<void> updateProductStock(String barcode, int newStock) async {
    final db = await _databaseHelper.database;

    await db.transaction((txn) async {
      await txn.update(
        'products',
        {'productStock': newStock},
        where: 'productBarcode = ?',
        whereArgs: [barcode],
      );

      final result = await txn.query(
        'products',
        columns: ['productName'],
        where: 'productBarcode = ?',
        whereArgs: [barcode],
      );

      final productName = result.isNotEmpty
          ? result.first['productName'] as String
          : 'Không xác định';

      if (newStock <= 2) {
        await _notificationRepository.addNotificationWithDb(
          txn,
          Notification(
            title: 'Cảnh báo tồn kho thấp!',
            body:
                'Sản phẩm "$productName" chỉ còn $newStock cái. Vui lòng bổ sung.',
            timestamp: DateTime.now(),
            type: 'warning',
            isRead: false,
          ),
        );
      }
    });
  }

  /// Thêm sản phẩm mới
  Future<void> addProduct(Product product) async {
    final db = await _databaseHelper.database;
    final hasInternet = await checkInternet();
    bool synced = false;

    try {
      if (hasInternet) {
        final response = await http.post(
          Uri.parse('$apiUrl/products/create'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(product.toJson()),
        );

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);
          if (responseData['_id'] != null) {
            //product = product.copyWith(serverId: responseData['_id']);
            synced = true;
          }
        }
      }

      await insertOrUpdateProduct(product, isSynced: synced);

      if (product.productStock <= 2) {
        await _notificationRepository.addNotification(
          Notification(
            title: 'Cảnh báo tồn kho thấp!',
            body:
                'Sản phẩm "${product.productName}" chỉ còn ${product.productStock} cái. Vui lòng bổ sung.',
            timestamp: DateTime.now(),
            type: 'warning',
            isRead: false,
          ),
        );
      }
    } catch (e) {
      print('❌ Lỗi khi thêm sản phẩm: $e');
      rethrow;
    }
  }

  /// Xóa sản phẩm
  Future<void> deleteProduct(String barcode) async {
    final db = await _databaseHelper.database;

    await db.transaction((txn) async {
      final result = await txn.query(
        'products',
        columns: ['productName', 'productStock'],
        where: 'productBarcode = ?',
        whereArgs: [barcode],
      );

      if (result.isEmpty) return;

      final productName = result.first['productName'] as String;
      final productStock = result.first['productStock'] as int;

      // Xóa sản phẩm
      await txn.delete(
        'products',
        where: 'productBarcode = ?',
        whereArgs: [barcode],
      );

      // Thêm thông báo nếu tồn kho thấp
      if (productStock <= 2) {
        await _notificationRepository.addNotificationWithDb(
          txn,
          Notification(
            title: 'Cảnh báo tồn kho thấp!',
            body:
                'Sản phẩm "$productName" đã bị xóa và chỉ còn $productStock cái. Vui lòng bổ sung.',
            timestamp: DateTime.now(),
            type: 'warning',
            isRead: false,
          ),
        );
      }
    });
  }
}
