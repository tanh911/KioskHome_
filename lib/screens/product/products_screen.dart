import 'dart:io';
import 'dart:math' as math;

import 'package:kioskhome/l10n/app_localizations.dart';
import 'package:kioskhome/models/product.dart';
import 'package:kioskhome/partApp/appBar.dart';
import 'package:kioskhome/providers/product_provider.dart';
import 'package:kioskhome/repository/product_repository.dart';
import 'package:kioskhome/screens/notification/notification_screen.dart';
import 'package:kioskhome/screens/product/product_detail_dialog.dart';
import 'package:kioskhome/screens/product/product_services.dart';
import 'package:kioskhome/screens/product/product_form_dialog.dart';
import 'package:flutter/material.dart';
import 'package:kioskhome/models/user.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ProductsScreen extends StatefulWidget {
  final User user;
  final void Function(Locale)? onLocaleChange;
  const ProductsScreen({super.key, required this.user, this.onLocaleChange});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  late final ProductService _productService;
  final ProductRepository _productRepo = ProductRepository();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<Product> _products = [];
  Product? _recentlyDeletedProduct; // Biến để lưu hóa đơn đã xóa gần đây
  bool _isLoading = false;
  int _unreadCount = 0; // Biến để lưu số lượng thông báo chưa đọc

  @override
  void initState() {
    super.initState();
    _productService = ProductService(productRepo: ProductRepository());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().loadProducts();
    });
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    _products = await _productService.fetchProducts();
    setState(() => _isLoading = false);
  }

  void _showAddProductDialog() {
    showDialog(
      context: context,
      builder:
          (context) => ProductFormDialog(
            onSubmit: (newProduct) async {
              await _productService.handleProductAdd(newProduct);
              _loadProducts();
            },
          ),
    );
  }

  Future<void> _handleRefresh() async {
    await _loadProducts();
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã làm mới dữ liệu')));
    }
  }

  List<Product> get _filteredProducts {
    if (_searchQuery.isEmpty) return _products;
    return _products
        .where(
          (r) =>
              r.productName.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ||
              r.id.toString().contains(_searchQuery),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final productProvider = context.watch<ProductProvider>();
    //print(productProvider);
    return Scaffold(
      appBar: MinimalAppBar(
        title: Text(loc.inventory),
        leading: _buildNotificationIcon(),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            color: Colors.white,
            onPressed: () => _showAddProductDialog(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            color: Colors.white,
            onPressed: _handleRefresh,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchField(loc, productProvider),
          Expanded(child: _buildProductList(loc, productProvider)),
        ],
      ),
    );
  }

  Widget _buildNotificationIcon() {
    return Stack(
      children: [
        IconButton(
          icon: const Icon(Icons.notifications),
          color: Colors.white,
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationScreen()),
            );
            _loadProducts();
          },
        ),
        if (_unreadCount > 0) _buildNotificationBadge(),
      ],
    );
  }

  Widget _buildNotificationBadge() {
    return Positioned(
      right: 6,
      top: 6,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(10),
        ),
        constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
        child: Text(
          '$_unreadCount',
          style: const TextStyle(color: Colors.white, fontSize: 10),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildSearchField(AppLocalizations loc, ProductProvider provider) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          labelText: loc.searchReceipt,
          suffixIcon: IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              _searchController.clear();
              provider.setSearchQuery('');
            },
          ),
          border: const OutlineInputBorder(),
        ),
        onChanged: provider.setSearchQuery,
      ),
    );
  }

  Widget _buildProductList(AppLocalizations loc, ProductProvider provider) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_products.isEmpty) return Center(child: Text(loc.noProducts));

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: ListView.builder(
        itemCount: _filteredProducts.length,
        itemBuilder: (context, index) {
          final product = _filteredProducts[index];
          return _buildProductCard(product, loc);
        },
      ),
    );
  }

  Widget _buildDeleteBackground() {
    return Container(
      color: Colors.red,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      child: const Icon(Icons.delete, color: Colors.white, size: 30),
    );
  }

  Future<bool?> _showDeleteConfirmationDialog() async {
    return await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Xác nhận xóa'),
            content: const Text('Bạn có chắc muốn xóa hóa đơn này?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Hủy'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Xóa', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
    );
  }

  Future<void> _handleDeleteProduct(String id) async {
    final deletedProduct = _products.firstWhere((r) => r.id == id);
    setState(() {
      _recentlyDeletedProduct = deletedProduct;
      _products.removeWhere((product) => product.id == id);
    });

    final snackBar = SnackBar(
      content: const Text('Đã xóa hóa đơn'),
      action: SnackBarAction(
        label: 'Hoàn tác',
        textColor: Colors.yellow,
        onPressed: () {
          if (_recentlyDeletedProduct != null) {
            setState(() {
              _products.add(_recentlyDeletedProduct!);
              _products.sort(
                (a, b) => b.productName.compareTo(a.productName),
              ); // Sắp xếp lại
            });
          }
        },
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);

    // Xóa thật sự sau khi Snackbar đóng
    await Future.delayed(const Duration(seconds: 5));
    if (_recentlyDeletedProduct != null && !_products.any((r) => r.id == id)) {
      await _productService.deleteProduct(id);
    }
  }

  Widget _buildProductCard(Product product, AppLocalizations loc) {
    return Dismissible(
      key: Key(product.id),
      direction: DismissDirection.endToStart,
      background: _buildDeleteBackground(),
      confirmDismiss: (direction) async {
        return await _showDeleteConfirmationDialog();
      },
      onDismissed: (direction) => _handleDeleteProduct(product.id),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Colors.grey[50]!],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.15),
              spreadRadius: 0,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            //onTap: () => _showProductDetails(product),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  /// Container ảnh với design đẹp hơn
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!, width: 1),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child:
                          product.productImage.isNotEmpty
                              ? _buildImageGrid(product.productImage)
                              : _buildPlaceholderImage(),
                    ),
                  ),

                  const SizedBox(width: 16),

                  /// Cột thông tin với layout cải tiến
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 8),

                        /// Tên sản phẩm
                        Text(
                          product.productName.isNotEmpty
                              ? '${product.productName.substring(0, 1).toUpperCase()}${product.productName.substring(1)} - ${_formatCurrency(product.productPrice)}'
                              : "Chưa có tên sản phẩm",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color:
                                product.productName.isNotEmpty
                                    ? Colors.grey[800]
                                    : Colors.grey[500],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          product.productStock > 0
                              ? '${loc.stock}: ${product.productStock}'
                              : "NaN",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color:
                                product.productName.isNotEmpty
                                    ? Colors.grey[800]
                                    : Colors.grey[500],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 12),

                        /// Row chứa thông tin phụ và nút action
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            /// Thông tin số lượng ảnh
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green[50],
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.image,
                                    size: 14,
                                    color: Colors.green[700],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${product.productImage.length} ảnh',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.green[700],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            /// Nút xem chi tiết
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _showProductDetails(product),
                                borderRadius: BorderRadius.circular(25),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.blue[50],
                                    borderRadius: BorderRadius.circular(25),
                                  ),
                                  child: Icon(
                                    Icons.info_outline,
                                    color: Colors.blue[600],
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Widget hiển thị grid ảnh
  Widget _buildImageGrid(List<String> images) {
    if (images.length == 1) {
      // 1 ảnh lớn
      return _buildImageItem(images.first, images, 0);
    } else if (images.length == 2) {
      // 2 ảnh dọc
      return Row(
        children:
            images.take(2).map((path) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: _buildImageItem(path, images, images.indexOf(path)),
                ),
              );
            }).toList(),
      );
    } else {
      // nhiều ảnh: hiển thị grid 2x2
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
        ),
        itemCount: math.min(images.length, 4),
        itemBuilder: (context, index) {
          if (index == 3 && images.length > 4) {
            // overlay "+X" ở ảnh cuối
            return Stack(
              fit: StackFit.expand,
              children: [
                _buildImageItem(images[index], images, index),
                Container(
                  color: Colors.black.withOpacity(0.6),
                  child: Center(
                    child: Text(
                      '+${images.length - 4}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          return _buildImageItem(images[index], images, index);
        },
      );
    }
  }

  /// Widget hiển thị 1 ảnh lớn
  Widget _buildSingleImage(List<String> images) {
    if (!File(images[0]).existsSync()) {
      return _buildPlaceholderImage();
    }

    return GestureDetector(
      onTap: () => _showImageDialog(images, initialIndex: 0),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          image: DecorationImage(
            image: FileImage(File(images[0])),
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }

  /// Widget hiển thị từng ảnh trong grid
  Widget _buildImageItem(String imagePath, List<String> images, int index) {
    final isNetwork = imagePath.startsWith('http');

    return GestureDetector(
      onTap: () => _showImageDialog(images, initialIndex: index),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child:
            isNetwork
                ? Image.network(
                  imagePath,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder: (_, __, ___) => _buildPlaceholderImage(),
                )
                : File(imagePath).existsSync()
                ? Image.file(
                  File(imagePath),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                )
                : _buildPlaceholderImage(),
      ),
    );
  }

  /// Widget placeholder khi không có ảnh
  Widget _buildPlaceholderImage() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_outlined, size: 40, color: Colors.grey[400]),
          const SizedBox(height: 8),
          Text(
            'Không có ảnh',
            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  /// Widget hiển thị ảnh bị lỗi
  Widget _buildBrokenImage() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: Colors.red[300],
          size: 24,
        ),
      ),
    );
  }

  /// Hiển thị dialog ảnh phóng to
  void _showImageDialog(List<String> imagePaths, {int initialIndex = 0}) {
    final PageController controller = PageController(initialPage: initialIndex);

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: Stack(
            children: [
              PageView.builder(
                controller: controller,
                itemCount: imagePaths.length,
                itemBuilder: (context, index) {
                  final path = imagePaths[index];
                  final isNetwork = path.startsWith('http');

                  return Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child:
                          isNetwork
                              ? Image.network(
                                path,
                                fit: BoxFit.contain,
                                errorBuilder:
                                    (_, __, ___) => _buildBrokenImage(),
                              )
                              : Image.file(File(path), fit: BoxFit.contain),
                    ),
                  );
                },
              ),

              /// nút đóng
              Positioned(
                top: 40,
                right: 40,
                child: Material(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.close, color: Colors.white, size: 24),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showProductDetails(Product product) {
    showDialog(
      context: context,
      builder:
          (context) =>
              ProductDetailDialog(product: product, productRepo: _productRepo),
    );
  }

  String _formatCurrency(double amount) {
    return NumberFormat.currency(
      locale: 'vi_VN',
      symbol: '₫',
      decimalDigits: 0,
    ).format(amount);
  }

  void _showEditProductDialog(Product product) {
    showDialog(
      context: context,
      builder:
          (context) => ProductFormDialog(
            product: product,
            onSubmit: (updatedProduct) async {
              await _productService.handleProductAdd(updatedProduct);
              _loadProducts();
            },
          ),
    );
  }
}
