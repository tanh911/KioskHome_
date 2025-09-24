import 'package:kioskhome/models/receipt.dart';

class Customer {
  final int? id; // ID trong SQLite
  final String customerName;
  final String? customerPhone;
  final String? storeId;
  final String? createdAt;
  final String? updatedAt;
  final String? onlineId; // MongoDB _id
  final bool isSynced;
  List<Receipt> customerHistory; // ✅ chính là history
  final double? customerDebt;
  final int? customerPoint;

  Customer({
    this.id,
    required this.customerName,
    this.customerPhone,
    this.storeId,
    this.createdAt,
    this.updatedAt,
    this.onlineId,
    this.isSynced = false,
    this.customerHistory = const [],
    this.customerDebt,
    this.customerPoint,
  });

  /// Map để lưu SQLite (không lưu receipts ở đây)
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'storeId': storeId,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'onlineId': onlineId,
      'isSynced': isSynced ? 1 : 0,
      'customerDebt': customerDebt ?? 0,
      'customerPoint': customerPoint ?? 0,
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id:
          map['id'] is int
              ? map['id'] as int
              : int.tryParse(map['id']?.toString() ?? ''),
      customerName: map['customerName']?.toString() ?? "Unknown",
      customerPhone: map['customerPhone']?.toString(),
      storeId: map['storeId']?.toString(),
      createdAt: map['createdAt']?.toString(),
      updatedAt: map['updatedAt']?.toString(),
      onlineId: map['onlineId']?.toString(),
      isSynced: (map['isSynced'] is int ? map['isSynced'] as int : 0) == 1,
      customerHistory: [], // receipts sẽ được load riêng bằng join
      customerDebt: (map['customerDebt'] as num?)?.toDouble(),
      customerPoint:
          map['customerPoint'] is int
              ? map['customerPoint'] as int
              : int.tryParse(map['customerPoint']?.toString() ?? '0'),
    );
  }

  /// JSON để sync lên Mongo (không gửi receipts trong body chính)
  Map<String, dynamic> toJson() {
    return {
      'customerName': customerName,
      if (customerPhone != null) 'customerTelephone': customerPhone,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (customerDebt != null) 'customerDebt': customerDebt,
      if (customerPoint != null) 'customerPointCollect': customerPoint,
    };
  }

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      customerName: json['customerName']?.toString() ?? "Unknown",
      customerPhone: json['customerTelephone']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
      onlineId: json['_id']?.toString(),
      customerHistory: [], // receipts load riêng từ API khác
      customerDebt: (json['customerDebt'] as num?)?.toDouble(),
      customerPoint:
          json['customerPointCollect'] is int
              ? json['customerPointCollect'] as int
              : int.tryParse(json['customerPointCollect']?.toString() ?? '0'),
      isSynced: true,
    );
  }

  Customer copyWith({
    int? id,
    String? customerName,
    String? customerPhone,
    String? storeId,
    String? createdAt,
    String? updatedAt,
    String? onlineId,
    bool? isSynced,
    List<Receipt>? customerHistory,
    double? customerDebt,
    int? customerPoint,
  }) {
    return Customer(
      id: id ?? this.id,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      storeId: storeId ?? this.storeId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      onlineId: onlineId ?? this.onlineId,
      isSynced: isSynced ?? this.isSynced,
      customerHistory: customerHistory ?? this.customerHistory,
      customerDebt: customerDebt ?? this.customerDebt,
      customerPoint: customerPoint ?? this.customerPoint,
    );
  }
}
