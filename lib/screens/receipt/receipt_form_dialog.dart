import 'package:kioskhome/models/shop.dart';
import 'package:kioskhome/models/user.dart';
import 'package:kioskhome/repository/product_repository.dart';
import 'package:kioskhome/screens/receipt/barcode_scanner_screen.dart';
import 'package:flutter/material.dart';
import 'package:kioskhome/models/receipt.dart';
import 'package:kioskhome/models/product.dart';
import 'package:intl/intl.dart';
import 'package:kioskhome/utils/functionHelper.dart';

class ReceiptFormDialog extends StatefulWidget {
  final Function(Receipt) onSubmit;
  final ProductRepository productRepo;
  // final Shop shop;
  final User user;
  const ReceiptFormDialog({
    super.key,
    //required this.shop,
    required this.onSubmit,
    required this.productRepo,
    required this.user,
  });

  @override
  State<ReceiptFormDialog> createState() => _ReceiptFormDialogState();
}

class _ReceiptFormDialogState extends State<ReceiptFormDialog> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _promoController = TextEditingController();
  final _cashController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  List<ReceiptItem> _items = [];
  FunctionHelper functionHelper = FunctionHelper();
  @override
  Widget build(BuildContext context) {
    final total = _calculateTotal();
    final discount = double.tryParse(_promoController.text) ?? 0;
    final finalAmount = total * (1 - discount / 100);
    final cash = double.tryParse(_cashController.text) ?? 0;
    final change = cash - finalAmount;

    return AlertDialog(
      title: const Text('Thêm hóa đơn mới'),
      content: SingleChildScrollView(
        child: Column(
          children: [
            _buildCustomerSection(),
            _buildProductListSection(),
            _buildBarcodeInputSection(),
            _buildPaymentSection(total, finalAmount, cash, change),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        ElevatedButton(onPressed: _submitForm, child: const Text('Lưu')),
      ],
    );
  }

  Future<void> _scanBarcode() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );

    if (result != null && mounted) {
      setState(() {
        _barcodeController.text = result; // gán barcode vào textfield
      });
    }
  }

  Widget _buildCustomerSection() {
    return Column(
      children: [
        const Text(
          "Thông tin khách hàng",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(labelText: 'Tên khách hàng'),
        ),
        TextField(
          controller: _phoneController,
          decoration: const InputDecoration(labelText: 'Số điện thoại'),
        ),
      ],
    );
  }

  Widget _buildProductListSection() {
    return Column(
      children: [
        const Divider(),
        const Text(
          "Danh sách sản phẩm",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        if (_items.isEmpty)
          const Text(
            "Chưa có sản phẩm nào",
            style: TextStyle(color: Colors.grey),
          ),
        ..._items.map((item) => _buildProductItem(item)),
      ],
    );
  }

  Widget _buildProductItem(ReceiptItem item) {
    return FutureBuilder<Product?>(
      future: widget.productRepo.fetchProductByBarcode(item.barcode),
      builder: (context, snapshot) {
        final productName = snapshot.data?.productName ?? item.barcode;
        return ListTile(
          title: Text(productName),
          subtitle: Text('${item.quantity} × ${_formatCurrency(item.price)}'),
          trailing: IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => setState(() => _items.remove(item)),
          ),
        );
      },
    );
  }

  Widget _buildBarcodeInputSection() {
    return Column(
      children: [
        const Divider(),
        TextField(
          controller: _barcodeController,
          decoration: InputDecoration(
            labelText: 'Nhập mã vạch',
            suffixIcon: IconButton(
              icon: const Icon(Icons.qr_code_scanner),
              onPressed: _scanBarcode,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: _addProduct,
          child: const Text('Thêm sản phẩm'),
        ),
      ],
    );
  }

  Widget _buildPaymentSection(
    double total,
    double finalAmount,
    double cash,
    double change,
  ) {
    final discount = double.tryParse(_promoController.text) ?? 0;
    final discountAmount = total * discount / 100;
    return Column(
      children: [
        const Divider(),
        TextField(
          controller: _promoController,
          decoration: const InputDecoration(labelText: 'Khuyến mãi (%)'),
        ),
        TextField(
          controller: _cashController,
          decoration: const InputDecoration(labelText: 'Khách đưa'),
        ),
        const SizedBox(height: 16),
        _buildAmountRow('Tổng cộng:', total),
        if (discount > 0)
          _buildAmountRow('Khuyến mãi:', -discountAmount, isRed: true),
        _buildAmountRow('Thành tiền:', finalAmount, isBold: true),
        _buildAmountRow('Tiền thối:', change, isBlue: true),
      ],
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
              color:
                  isRed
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

  double _calculateTotal() {
    return _items.fold(0, (sum, item) => sum + (item.price * item.quantity));
  }

  Future<void> _addProduct() async {
    final barcode = _barcodeController.text.trim();
    if (barcode.isEmpty) return;

    final product = await widget.productRepo.fetchProductByBarcode(barcode);
    if (product == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Không tìm thấy sản phẩm')));
      return;
    }

    setState(() {
      final existing = _items.indexWhere((item) => item.barcode == barcode);
      if (existing >= 0) {
        _items[existing] = _items[existing].copyWith(
          quantity: _items[existing].quantity + 1,
        );
      } else {
        _items.add(
          ReceiptItem(
            barcode: barcode,
            quantity: 1,
            price: product.productPrice,
            receiptId: '',
          ),
        );
      }
      _barcodeController.clear();
    });
  }

  Future<void> _submitForm() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Vui lòng thêm sản phẩm')));
      return;
    }

    final receipt = Receipt(
      customerName: _nameController.text.trim(),
      customerPhone: _phoneController.text.trim(),
      date: _selectedDate,
      // storeId: functionHelper.generateStoreId(
      //   widget.user.storeId,
      //   //widget.shop.shopName,
      // ),
      items: _items,
      discountAmount:
          _calculateTotal() *
          (double.tryParse(_promoController.text) ?? 0) /
          100,
      finalAmount:
          _calculateTotal() *
          (1 - (double.tryParse(_promoController.text) ?? 0) / 100),
      backCash: double.tryParse(_cashController.text) ?? 0,
      id: null,
    );

    widget.onSubmit(receipt);
    Navigator.pop(context);
  }
}
