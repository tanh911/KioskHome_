import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kioskhome/l10n/app_localizations.dart';
import 'package:kioskhome/models/customer.dart';
import 'package:kioskhome/models/product.dart';
import 'package:kioskhome/models/receipt.dart';
import 'package:kioskhome/repository/customer_repository.dart';
import 'package:kioskhome/repository/product_repository.dart';
import 'package:kioskhome/partApp/appBar.dart';
import 'package:kioskhome/screens/receipt/receipt_detail_dialog.dart';

class CustomerScreen extends StatefulWidget {
  final void Function(Locale)? onLocaleChange;
  const CustomerScreen({super.key, this.onLocaleChange});

  @override
  State<CustomerScreen> createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen> {
  late CustomerRepository _customerRepo;
  late ProductRepository _productRepo;

  List<Customer> _customers = [];
  Map<String, String> _productCache = {};
  bool _isLoading = true;
  String _errorMessage = '';
  List<Customer> _filteredCustomers = [];
  String _searchQuery = '';
  final _searchController = TextEditingController();
  @override
  void initState() {
    super.initState();
    _customerRepo = CustomerRepository();
    _productRepo = ProductRepository();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Load all products for cache
      final products = await _productRepo.fetchProducts();
      _productCache = {for (var p in products) p.productBarcode: p.productName};

      // Load all customers (online + offline, receipts đã parse sẵn)
      final customers = await _customerRepo.getAllCustomers(forceOnline: true);

      // Không cần gọi fetchReceiptsForCustomer nữa
      // for (var c in customers) {
      //   print(c.onlineId);
      //   print(
      //     "📦 Customer ${c.customerName} có ${c.customerHistory.length} hóa đơn",
      //   );
      // }

      setState(() {
        _customers = customers.reversed.toList();
        _filteredCustomers = List.from(_customers); // ✅ sửa lại dòng này
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Không thể tải dữ liệu: $e';
        _isLoading = false;
      });
    }
  }

  void _showReceiptDetails(Receipt receipt) {
    showDialog(
      context: context,
      builder:
          (context) =>
              ReceiptDetailDialog(receipt: receipt, productRepo: _productRepo),
    );
  }

  Widget _buildSearchField(AppLocalizations loc) {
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
              _searchCustomers('');
            },
          ),
          border: const OutlineInputBorder(),
        ),
        onChanged: _searchCustomers,
      ),
    );
  }

  void _searchCustomers(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  void _filterCustomers(String query) {
    setState(() {
      _searchQuery = query;
      if (_searchQuery.isEmpty) {
        _filteredCustomers = List.from(
          _customers,
        ); // Hiển thị tất cả nếu không có từ khóa
      } else {
        _filteredCustomers =
            _customers.where((customer) {
              final customerName = customer.customerName.toLowerCase();
              final customerPhone = customer.customerPhone?.toLowerCase() ?? '';
              final searchLower = _searchQuery.toLowerCase();
              return customerName.contains(searchLower) ||
                  customerPhone.contains(searchLower);
            }).toList();
      }
    });
  }

  String _getProductName(String barcode) {
    return _productCache[barcode] ?? barcode;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MinimalAppBar(
        title: const Text('Khách Hàng'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadData,
          ),
        ],
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              onChanged: _filterCustomers,
              decoration: InputDecoration(
                labelText: 'Tìm kiếm khách hàng',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _filterCustomers('');
                  },
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _errorMessage.isNotEmpty
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_errorMessage, textAlign: TextAlign.center),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: _loadData,
                            child: const Text('Thử lại'),
                          ),
                        ],
                      ),
                    )
                    : _filteredCustomers.isEmpty
                    ? const Center(
                      child: Text('Không có khách hàng nào trong hệ thống.'),
                    )
                    : ListView.builder(
                      itemCount: _filteredCustomers.length,
                      itemBuilder: (context, index) {
                        final customer = _filteredCustomers[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          elevation: 2,
                          child: ExpansionTile(
                            leading: CircleAvatar(
                              child: Text(
                                customer.customerName.isNotEmpty
                                    ? customer.customerName[0].toUpperCase()
                                    : "?",
                              ),
                            ),
                            title: Text(
                              customer.customerName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              'Điện thoại: ${customer.customerPhone ?? "N/A"}',
                            ),
                            children: [
                              if (customer.customerHistory.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: Text('Chưa có hóa đơn nào'),
                                )
                              else
                                ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: customer.customerHistory.length,
                                  itemBuilder: (context, rIndex) {
                                    final receipt =
                                        customer.customerHistory[rIndex];
                                    return ListTile(
                                      title: Text(
                                        "Hóa đơn #${receipt.id ?? ''}",
                                      ),
                                      subtitle: Text(
                                        DateFormat(
                                          'dd/MM/yyyy HH:mm',
                                        ).format(receipt.date.toLocal()),
                                      ),
                                      trailing: Text(
                                        "${receipt.finalAmount?.toStringAsFixed(0) ?? '0'} đ",
                                      ),
                                      onTap: () {
                                        // Xử lý khi nhấn vào hóa đơn
                                        // Ví dụ: mở trang chi tiết hóa đơn
                                        _showReceiptDetails(receipt);
                                      },
                                    );
                                  },
                                ),
                            ],
                          ),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}
