import 'dart:convert';

class Product {
  final String id;
  final String productName;
  final String productBarcode;
  final String? serverId;
  final bool isSynced;
  final int productStock;
  final double productPrice;
  final List<String> productImage;
  final String? storeId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Product({
    required this.id,
    required this.productName,
    required this.productBarcode,
    required this.productStock,
    this.isSynced = false,
    this.serverId,
    required this.productPrice,
    this.productImage = const [],
    required this.storeId,
    this.createdAt,
    this.updatedAt,
  });

  /// ✅ Dùng cho SQLite
  Map<String, dynamic> toMap() {
    return {
      '_id': id, // Quan trọng: dùng _id để đồng bộ với MongoDB
      'productName': productName,
      'productBarcode': productBarcode,
      'productStock': productStock,
      'isSynced': isSynced ? 1 : 0, // Chuyển đổi bool sang int
      'serverId': serverId, // Dùng để đồng bộ với MongoDB
      'productPrice': productPrice,
      'productImage': jsonEncode(productImage), // Encode List<String>
      'storeId': storeId,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['_id'] ?? map['id'] ?? '',
      productName: map['productName'] ?? '',
      productBarcode: map['productBarcode'] ?? '',
      productStock: map['productStock'] ?? 0,
      isSynced: map['isSynced'] == 1,
      serverId: map['serverId'], // Dùng để đồng bộ với MongoDB
      productPrice: (map['productPrice'] as num?)?.toDouble() ?? 0.0,
      productImage:
          map['productImage'] != null
              ? List<String>.from(jsonDecode(map['productImage']))
              : [],
      storeId: map['storeId'],
      createdAt:
          map['createdAt'] != null ? DateTime.tryParse(map['createdAt']) : null,
      updatedAt:
          map['updatedAt'] != null ? DateTime.tryParse(map['updatedAt']) : null,
    );
  }

  /// ✅ Dùng cho MongoDB JSON hoặc API response
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: (json['id'] ?? json['_id'])?.toString() ?? '',
      productName: json['productName'] ?? '',
      productBarcode: json['productBarcode'] ?? '',
      productStock: json['productStock'] ?? 0,
      isSynced: json['isSynced'] == true || json['isSynced'] == 1,
      serverId: json['_id'], // Dùng để đồng bộ với MongoDB
      productPrice: (json['productPrice'] as num?)?.toDouble() ?? 0.0,
      productImage:
          json['productImage'] != null
              ? List<String>.from(json['productImage'])
              : [],
      storeId: json['storeId'],
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'])
              : null,
      updatedAt:
          json['updatedAt'] != null
              ? DateTime.tryParse(json['updatedAt'])
              : null,
    );
  }

  /// ✅ Dùng khi gửi lên server
  Map<String, dynamic> toJson() {
    return {
      '_id': id, // dùng _id để backend MongoDB nhận
      'productName': productName,
      'productBarcode': productBarcode,
      'productStock': productStock,
      'isSynced': isSynced ? 1 : 0, // Chuyển đổi bool sang int
      'serverId': serverId, // Dùng để đồng bộ với MongoDB
      'productPrice': productPrice,
      'productImage': productImage, // gửi đúng List<String>
      'storeId': storeId,
      'createdAt':
          createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'updatedAt':
          updatedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
  }
}
