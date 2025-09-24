import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:kioskhome/models/shop.dart';

class ShopRepository {
  final String userId;
  final String apiUrl;
  final String token;

  ShopRepository({
    required this.userId,
    required this.apiUrl,
    required this.token,
  });

  Future<Shop> createShop(String name, String? address) async {
    final response = await http.post(
      Uri.parse('$apiUrl/shops/create'), // endpoint backend
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'userId': userId,
        'shopName': name,
        'address': address,
        //'storeId': '${ownStore}_$userId',
      }),
    );

    print('Status: ${response.statusCode}');
    print('Body: ${response.body}');

    if (response.statusCode == 201) {
      final body = jsonDecode(response.body);
      return Shop.fromJson(body['shop']);
    } else {
      throw Exception(
        jsonDecode(response.body)['error'] ?? 'Failed to create shop',
      );
    }
  }

  Future<Shop> getShopById(String id) async {
    final response = await http.get(
      Uri.parse('$apiUrl/shops/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> body = jsonDecode(response.body);
      return Shop.fromJson(body); // body là object shop
    } else {
      throw Exception('Failed to fetch shop');
    }
  }

  Future<List<Shop>> getShops() async {
    final response = await http.get(
      Uri.parse('$apiUrl/shops/${userId}'), // ✅ bỏ dấu cách
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> body = jsonDecode(response.body);
      final List data = body['shops'] ?? [];
      return data.map((json) => Shop.fromJson(json)).toList();
    } else {
      throw Exception('Failed to fetch shops');
    }
  }

  Future<void> deleteShop(String id) async {
    final url = Uri.parse('$apiUrl/shops/delete/$id');
    final response = await http.delete(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete shop: ${response.body}');
    }
  }

  Future<Shop> updateShop(String id, String name, String address) async {
    final url = Uri.parse('$apiUrl//shops/update/$id');
    final response = await http.put(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'shopName': name, 'address': address}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Shop.fromJson(data);
    } else {
      throw Exception('Failed to update shop: ${response.body}');
    }
  }
}
