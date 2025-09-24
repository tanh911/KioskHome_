class Shop {
  final String id;
  final String shopName;
  final String? address;

  Shop({required this.id, required this.shopName, this.address});

  factory Shop.fromJson(Map<String, dynamic> json) {
    return Shop(
      id: json['_id'],
      shopName: json['shopName'],
      address: json['address'],
    );
  }
}
