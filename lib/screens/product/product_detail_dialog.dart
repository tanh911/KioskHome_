import 'package:kioskhome/models/product.dart';
import 'package:kioskhome/repository/product_repository.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ProductDetailDialog extends StatelessWidget {
  final Product product;
  final ProductRepository productRepo;
  const ProductDetailDialog({
    super.key,
    required this.product,
    required this.productRepo,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'CHI TIẾT SẢN PHẨM',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            _buildDetailRow('Tên sản phẩm', product.productName),
            _buildDetailRow('Mã vạch', product.productBarcode),

            const SizedBox(height: 16),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('ĐÓNG'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Text(value),
        ],
      ),
    );
  }

  Widget _buildProductItem(Product item) {
    return FutureBuilder<Product?>(
      future: productRepo.fetchProductByBarcode(item.productBarcode),
      builder: (context, snapshot) {
        final productName = snapshot.data?.productName ?? item.productBarcode;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(productName)),
              Text(
                '${item.productStock} × ${_formatCurrency(item.productPrice)}',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAmountRow(
    String label,
    double amount, {
    bool isBold = false,
    bool isRed = false,
    bool isBlue = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            _formatCurrency(amount),
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isRed
                  ? Colors.red
                  : isBlue
                  ? Colors.blue
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  String _formatCurrency(double amount) {
    return NumberFormat.currency(locale: 'vi_VN', symbol: '₫').format(amount);
  }
}
