import 'package:kioskhome/models/customer.dart';
// Đảm bảo import customer.dart nếu Customer được dùng

class Receipt {
  final String? id;
  final int? customerId;
  final String? serverId;
  final bool isSynced;
  final String customerName;
  final String? customerPhone; // Thêm trường này nếu cần
  final DateTime date;
  Customer? customer; // Có thể dùng để load thông tin khách đầy đủ
  final double? discountAmount;
  final double? finalAmount;
  final double? backCash; // Trường backCash mới
  final String? storeId;

  late List<ReceiptItem> items;

  // Constructor
  Receipt({
    this.id,
    this.customerId,
    this.serverId,
    this.isSynced = false,
    required this.customerName,
    this.customerPhone, // Thêm trường này nếu cần
    required this.date,
    this.customer,
    this.discountAmount,
    this.finalAmount,
    this.backCash, // Đã thêm vào constructor
    this.storeId,
    List<ReceiptItem>? items,
  }) : items = items ?? [];

  // Getter để tính tổng số tiền của hóa đơn
  double get totalAmount {
    return items.fold<double>(
      0,
      (sum, item) => sum + (item.price * item.quantity),
    );
  }

  // Chuyển đối tượng Receipt sang Map để lưu vào SQLite
  // Đã cập nhật để bao gồm 'backCash'
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customerId': customerId,
      'serverId': serverId,
      'isSynced': isSynced ? 1 : 0,
      'customerName': customerName,
      'customerPhone': customerPhone, // phải chính xác
      'date': date.millisecondsSinceEpoch,
      'discountAmount': discountAmount,
      'finalAmount': finalAmount,
      'backCash': backCash,
      'storeId': storeId,
    };
  }

  // Tạo đối tượng Receipt từ Map (đọc từ SQLite)
  // Đã cập nhật để bao gồm 'backCash' và xử lý an toàn
  factory Receipt.fromMap(Map<String, dynamic> map) {
    return Receipt(
      id: map['_id']?.toString(),
      serverId: map['serverId']?.toString(),
      customerId:
          map['customerId'] is int
              ? map['customerId'] as int
              : int.tryParse(map['customerId']?.toString() ?? ''),
      isSynced: map['isSynced'] == 1 || map['isSynced'] == true,
      customerName: map['customerName']?.toString() ?? 'Khách lẻ',
      customerPhone: map['customerPhone']?.toString(),
      date: DateTime.fromMillisecondsSinceEpoch(
        map['date'] is int
            ? map['date'] as int
            : int.tryParse(map['date']?.toString() ?? '') ?? 0,
      ),
      discountAmount:
          map['discountAmount'] != null
              ? (map['discountAmount'] is num
                  ? (map['discountAmount'] as num).toDouble()
                  : double.tryParse(map['discountAmount'].toString()) ?? 0.0)
              : 0.0,
      finalAmount:
          map['finalAmount'] != null
              ? (map['finalAmount'] is num
                  ? (map['finalAmount'] as num).toDouble()
                  : double.tryParse(map['finalAmount'].toString()) ?? 0.0)
              : 0.0,
      backCash:
          map['backCash'] != null
              ? (map['backCash'] is num
                  ? (map['backCash'] as num).toDouble()
                  : double.tryParse(map['backCash'].toString()) ?? 0.0)
              : 0.0,
      storeId: map['storeId']?.toString(),
      items:
          (map['items'] as List?)
              ?.map((e) => ReceiptItem.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'customerId': customerId,
      'serverId': serverId,
      'isSynced': isSynced ? 1 : 0,
      'customerName': customerName,
      'customerPhone': customerPhone, // Thêm trường này nếu cần
      'date': date.toIso8601String(),
      'discountAmount': discountAmount,
      'finalAmount': finalAmount,
      'backCash': backCash, // <--- Đã thêm backCash vào JSON
      'storeId': storeId,
      // Chưa bao gồm items vì chúng ta sẽ xử lý riêng
      'items': items.map((e) => e.toJson()).toList(),
    };
  }

  factory Receipt.fromJson(Map<String, dynamic> json) {
    return Receipt(
      id: json['_id']?.toString(),
      serverId: json['_id']?.toString(), // ⚡ map onlineId
      customerName: json['customerName'] ?? '',
      customerPhone: json['customerPhone'],
      date: DateTime.parse(json['date']),
      discountAmount: (json['discountAmount'] ?? 0).toDouble(),
      finalAmount: (json['finalAmount'] ?? 0).toDouble(),
      backCash: (json['backCash'] ?? 0).toDouble(),
      storeId: json['storeId'],
      items:
          (json['items'] as List<dynamic>?)
              ?.map(
                (item) => ReceiptItem.fromJson(item as Map<String, dynamic>),
              )
              .toList() ??
          [], // ⚡ map items
    );
  }

  // Phương thức copyWith để tạo một bản sao với các thuộc tính đã thay đổi
  // Đã cập nhật để bao gồm 'backCash'
  Receipt copyWith({
    String? id,
    int? customerId,
    String? serverId,
    bool? isSynced,
    String? customerName,
    String? customerPhone, // Thêm trường này nếu cần
    DateTime? date,
    List<ReceiptItem>? items,
    double? discountAmount,
    double? finalAmount,
    double? backCash, // <--- Đã thêm backCash vào copyWith
    String? storeId,
  }) {
    return Receipt(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      serverId: serverId ?? this.serverId,
      isSynced: isSynced ?? this.isSynced,
      customerName: customerName ?? this.customerName,
      customerPhone:
          customerPhone ?? this.customerPhone, // Thêm trường này nếu cần
      date: date ?? this.date,
      customer: customer ?? this.customer,
      discountAmount: discountAmount ?? this.discountAmount,
      finalAmount: finalAmount ?? this.finalAmount,
      backCash: backCash ?? this.backCash, // <--- Đã xử lý backCash
      storeId: storeId ?? this.storeId,
      items: items ?? this.items ?? [],
    );
  }
}

// --- Class ReceiptItem (không đổi, chỉ giữ nguyên để tiện) ---
class ReceiptItem {
  final int? id; // int? cho id, vì có thể null khi tạo mới
  final String receiptId; // ID của hóa đơn mà item này thuộc về
  final String barcode;
  final int quantity;
  final double price;

  // Constructor
  ReceiptItem({
    this.id,
    required this.receiptId,
    required this.barcode,
    required this.quantity,
    required this.price,
  });

  // Chuyển đối tượng ReceiptItem sang Map để lưu vào SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'receiptId': receiptId.toString(),
      'barcode': barcode,
      'quantity': quantity,
      'price': price,
    };
  }

  // Tạo đối tượng ReceiptItem từ Map (đọc từ SQLite)
  factory ReceiptItem.fromMap(Map<String, dynamic> map) {
    return ReceiptItem(
      id:
          map['id'] is int
              ? map['id'] as int
              : int.tryParse(map['id']?.toString() ?? ''),
      receiptId: map['receiptId']?.toString() ?? '',
      barcode: map['barcode']?.toString() ?? '',
      quantity:
          map['quantity'] is int
              ? map['quantity'] as int
              : int.tryParse(map['quantity']?.toString() ?? '1') ?? 1,
      price:
          map['price'] is num
              ? (map['price'] as num).toDouble()
              : double.tryParse(map['price']?.toString() ?? '0') ?? 0.0,
    );
  }

  // Thêm phương thức fromJson để dùng cho Receipt.fromJson
  factory ReceiptItem.fromJson(Map<String, dynamic> json) {
    return ReceiptItem(
      receiptId:
          json['receiptId']?.toString() ?? json['_receiptId']?.toString() ?? '',
      barcode: json['barcode']?.toString() ?? '',
      quantity:
          json['quantity'] is int
              ? json['quantity'] as int
              : int.tryParse(json['quantity']?.toString() ?? '1') ?? 1,
      price:
          json['price'] is num
              ? (json['price'] as num).toDouble()
              : double.tryParse(json['price']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'barcode': barcode,
    'quantity': quantity,
    'price': price,
  };
  // Phương thức copyWith (không đổi)
  ReceiptItem copyWith({
    int? id,
    String? receiptId,
    String? barcode,
    int? quantity,
    double? price,
  }) {
    return ReceiptItem(
      id: id ?? this.id,
      receiptId: receiptId ?? this.receiptId,
      barcode: barcode ?? this.barcode,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
    );
  }
}
