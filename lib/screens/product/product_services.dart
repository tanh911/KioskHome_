import 'dart:convert';
import 'package:kioskhome/repository/product_repository.dart';
import 'package:http/http.dart' as http;
import 'package:kioskhome/models/product.dart';
import 'package:kioskhome/services/db_helper.dart';

class ProductService {
  final ProductRepository _productRepo;

  ProductService({required ProductRepository productRepo})
    : _productRepo = productRepo;

  Future<List<Product>> fetchProducts() async {
    return await _productRepo.fetchProducts();
  }

  Future<void> handleProductAdd(Product newProduct) async {
    await _productRepo.addProduct(newProduct);
  }

  Future<void> deleteProduct(String productId) async {
    await _productRepo.deleteProduct(productId);
  }

  // final String? _apiUrl;
  // final DBHelper _dbHelper;

  // ProductService({required String? apiUrl, required DBHelper dbHelper})
  //   : _apiUrl = apiUrl,
  //     _dbHelper = dbHelper;

  // Future<List<Product>> fetchProducts(String storeId) async {
  //   List<Product> products = [];
  //   try {
  //     final response = await http.get(Uri.parse('$_apiUrl/products/show'));
  //     if (response.statusCode == 200) {
  //       final List<dynamic> jsonList = jsonDecode(response.body);
  //       products = jsonList.map((json) => Product.fromJson(json)).toList();
  //       await _dbHelper.clearAllProducts();
  //       for (var product in products) {
  //         await _dbHelper.insertProduct(product);
  //       }
  //     } else {
  //       products = await _dbHelper.getAllProducts();
  //     }
  //   } catch (e) {
  //     products = await _dbHelper.getAllProducts();
  //   }
  //   return products;
  // }

  // Future<void> handleProductAdd(Product newProduct) async {
  //   final response = await http.post(
  //     Uri.parse('$_apiUrl/products/create'),
  //     headers: {'Content-Type': 'application/json'},
  //     body: jsonEncode(newProduct.toJson()),
  //   );
  //   if (response.statusCode == 200) {
  //     await _dbHelper.insertOrUpdateProduct(newProduct, isSynced: true);
  //   } else {
  //     await _dbHelper.insertOrUpdateProduct(newProduct, isSynced: false);
  //   }
  // }

  // Future<void> deleteProduct(String productId) async {
  //   try {
  //     final response = await http.delete(
  //       Uri.parse('$_apiUrl/products/delete/$productId'),
  //     );
  //     if (response.statusCode == 200) {
  //       await _dbHelper.deleteProduct(productId);
  //     }
  //   } catch (e) {
  //     await _dbHelper.markProductAsDeleted(productId);
  //   }
  // }
}
