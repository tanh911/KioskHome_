import 'package:kioskhome/models/product.dart';
import 'package:flutter/material.dart';
import 'package:kioskhome/models/receipt.dart';
import 'package:kioskhome/repository/product_repository.dart';
import 'package:intl/intl.dart';

class ReceiptDetailDialog extends StatelessWidget {
  final Receipt receipt;
  final ProductRepository productRepo;

  const ReceiptDetailDialog({
    super.key,
    required this.receipt,
    required this.productRepo,
  });

  @override
  Widget build(BuildContext context) {
    final total = receipt.items.fold(
      0.0,
      (sum, item) => sum + (item.price * item.quantity),
    );
    final discount = receipt.discountAmount ?? 0;
    final finalAmount = receipt.finalAmount ?? 0;
    final cash = receipt.backCash ?? 0;
    final change = cash - finalAmount;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'CHI TIẾT HÓA ĐƠN',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            _buildDetailRow('Khách hàng:', receipt.customerName),
            _buildDetailRow(
              'Ngày:',
              DateFormat('dd/MM/yyyy HH:mm').format(receipt.date),
            ),
            const SizedBox(height: 16),
            const Text(
              'DANH SÁCH SẢN PHẨM',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            ...receipt.items.map((item) => _buildProductItem(item)),
            const Divider(),
            _buildAmountRow('Tổng cộng:', total as double),
            if (discount > 0)
              _buildAmountRow('Khuyến mãi:', -discount, isRed: true),
            _buildAmountRow('Thành tiền:', finalAmount, isBold: true),
            if (cash > 0)
              _buildAmountRow('Tiền khách đưa:', cash, isBlue: true),
            if (change > 0) _buildAmountRow('Tiền thối:', change, isBlue: true),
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

  Widget _buildProductItem(ReceiptItem item) {
    return FutureBuilder<Product?>(
      future: productRepo.fetchProductByBarcode(item.barcode),
      builder: (context, snapshot) {
        final productName = snapshot.data?.productName ?? item.barcode;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(productName)),
              Text('${item.quantity} × ${_formatCurrency(item.price)}'),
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
