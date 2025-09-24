import 'package:kioskhome/models/product.dart';
import 'package:kioskhome/models/user.dart';
import 'package:kioskhome/screens/product/product_services.dart';
import 'package:flutter/widgets.dart';

class ProductProvider with ChangeNotifier {
  late final ProductService _productService;
  List<Product> _product = [];
  bool _isLoading = false;
  String _searchQuery = '';
  String? _error;

  ProductProvider(this._productService);
  String get searchQuery => _searchQuery;

  List<Product> get product => _product;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadProducts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _product = await _productService
          .fetchProducts(); // Thay 'storeId' bằng ID cửa hàng thực tế
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> addProduct(Product product) async {
    try {
      await _productService.handleProductAdd(product);
      await loadProducts(); // Reload data
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteProduct(String id) async {
    try {
      await _productService.deleteProduct(id);
      _product.removeWhere((p) => p.id == id);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Future<void> updateProduct(Product product) async {
  //   try {
  //     await _productService.updateProduct(product);
  //     await loadProducts(); // Reload data
  //   } catch (e) {
  //     _error = e.toString();
  //     notifyListeners();
  //     rethrow;
  //   }
  // }

  // Future<Product?> getProductById(String id) async {
  //   try {
  //     return await _productService.getProductById(id);
  //   } catch (e) {
  //     _error = e.toString();
  //     notifyListeners();
  //     return null;
  //   }
  // }

  // Future<List<Product>> searchProducts(String query) async {
  //   try {
  //     return await _productService.searchProducts(query);
  //   } catch (e) {
  //     _error = e.toString();
  //     notifyListeners();
  //     return [];
  //   }
  // }
}
