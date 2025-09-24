class User {
  final String? id;
  final String username;
  final String role; // ví dụ: 'owner', 'staff'
  final String storeId; // nếu cần thiết
  String? token;
  final String? createdAt;
  Map<String, dynamic>? subscription;
  User({
    this.id,
    required this.username,
    required this.role,
    required this.storeId,
    this.token,
    this.createdAt,
    this.subscription,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'role': role,
      'storeId': storeId, // thêm trường store_id nếu cần
      'created_at': createdAt,
      'token': token,
      'subscription': subscription,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      username: map['username'],
      role: map['role'],
      storeId:
          map['storeId'] ??
          '', // nếu không có trường này, mặc định là chuỗi rỗng
      createdAt: map['created_at'],
      token: map['token'],
    );
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      username: json['username'] ?? '',
      role: json['role'] ?? '',
      storeId:
          json['storeId'] ??
          '', // nếu không có trường này, mặc định là chuỗi rỗng
      createdAt: json['created_at'],
      token: json['token'],
      subscription: json['subscription'],
    );
  }
}
