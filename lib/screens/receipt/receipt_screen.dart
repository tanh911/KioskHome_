import 'package:kioskhome/models/customer.dart';
import 'package:kioskhome/models/receipt.dart';
import 'package:kioskhome/models/shop.dart';
import 'package:kioskhome/providers/receipt_provider.dart';
import 'package:kioskhome/repository/customer_repository.dart';
import 'package:kioskhome/repository/product_repository.dart';
import 'package:kioskhome/repository/receipt_repository.dart';
import 'package:kioskhome/repository/shop_repository.dart';
import 'package:kioskhome/screens/receipt/receipt_detail_dialog.dart';
import 'package:kioskhome/screens/receipt/receipt_form_dialog.dart';
import 'package:kioskhome/screens/receipt/receipt_service.dart';
import 'package:flutter/material.dart';
import 'package:kioskhome/l10n/app_localizations.dart';
import 'package:kioskhome/models/user.dart';
import 'package:kioskhome/partApp/appBar.dart';
import 'package:kioskhome/repository/notification_repository.dart';
import 'package:kioskhome/screens/notification/notification_screen.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ReceiptScreen extends StatefulWidget {
  final User user;
  final void Function(Locale)? onLocaleChange;
  const ReceiptScreen({super.key, required this.user, this.onLocaleChange});

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  late final ShopRepository shopRepository;
  late final ReceiptService _receiptService;
  late final NotificationRepository _notificationRepo;
  late final ProductRepository _productRepo;
  final CustomerRepository _customerRepo = CustomerRepository();
  Receipt? _recentlyDeletedReceipt;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  int _unreadCount = 0;
  String test = '';
  List<Receipt> _receipts = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    test = widget.user.storeId;
    shopRepository = ShopRepository(
      userId: widget.user.username,
      apiUrl: 'https://api.kioskhome.app',
      token: widget.user.token ?? '',
    );
    _receiptService = ReceiptService(
      receiptRepo: ReceiptRepository(),
      customerRepo: CustomerRepository(),
    );
    _notificationRepo = NotificationRepository();
    _productRepo = ProductRepository();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReceiptProvider>().loadReceipts();
    });
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    _unreadCount = await _notificationRepo.getUnreadNotificationCount();
    _receipts = await _receiptService.getAllReceipts();
    _receipts.sort(
      (a, b) => b.date.compareTo(a.date),
    ); // Sắp xếp theo ngày giảm dần
    setState(() => _isLoading = false);
  }

  Future<void> _handleRefresh() async {
    await _loadData();
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã làm mới dữ liệu')));
    }
  }

  void _searchReceipts(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  List<Receipt> get _filteredReceipts {
    if (_searchQuery.isEmpty) return _receipts;
    return _receipts
        .where(
          (r) =>
              r.customerName.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ||
              r.id.toString().contains(_searchQuery),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final receiptProvider = context.watch<ReceiptProvider>();
    print(receiptProvider);
    return Scaffold(
      appBar: MinimalAppBar(
        title: Text(loc.invoice),
        leading: _buildNotificationIcon(),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            color: Colors.white,
            onPressed: () => _showCreateReceiptDialog(),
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
          _buildSearchField(loc, receiptProvider),
          Expanded(child: _buildReceiptList(loc, receiptProvider)),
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
            _loadData();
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

  Widget _buildSearchField(AppLocalizations loc, ReceiptProvider provider) {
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
              _searchReceipts('');
            },
          ),
          border: const OutlineInputBorder(),
        ),
        onChanged: _searchReceipts,
      ),
    );
  }

  Widget _buildReceiptList(AppLocalizations loc, ReceiptProvider provider) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_receipts.isEmpty) return Center(child: Text(loc.noReceipts));

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: ListView.builder(
        itemCount: _filteredReceipts.length,
        itemBuilder: (context, index) {
          final receipt = _filteredReceipts[index];
          return _buildReceiptCard(receipt, loc);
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

  Future<void> _handleDeleteReceipt(String id) async {
    final deletedReceipt = _receipts.firstWhere((r) => r.id == id);
    setState(() {
      _recentlyDeletedReceipt = deletedReceipt;
      _receipts.removeWhere((receipt) => receipt.id == id);
    });

    final snackBar = SnackBar(
      content: const Text('Đã xóa hóa đơn'),
      action: SnackBarAction(
        label: 'Hoàn tác',
        textColor: Colors.yellow,
        onPressed: () {
          if (_recentlyDeletedReceipt != null) {
            setState(() {
              _receipts.add(_recentlyDeletedReceipt!);
              _receipts.sort((a, b) => b.date.compareTo(a.date)); // Sắp xếp lại
            });
          }
        },
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);

    // Xóa thật sự sau khi Snackbar đóng
    await Future.delayed(const Duration(seconds: 5));
    if (_recentlyDeletedReceipt != null && !_receipts.any((r) => r.id == id)) {
      await _receiptService.deleteReceipt(id);
    }
  }

  Widget _buildReceiptCard(Receipt receipt, AppLocalizations loc) {
    final total = receipt.items.fold(
      0.0,
      (sum, item) => sum + (item.price * item.quantity),
    );
    final discount = receipt.discountAmount ?? 0;
    final finalAmount = total - discount;
    final cash = receipt.backCash ?? 0;
    final change = cash - finalAmount;

    return Dismissible(
      key: Key(receipt.id.toString()),
      direction: DismissDirection.endToStart,
      background: _buildDeleteBackground(),
      confirmDismiss: (direction) async {
        return await _showDeleteConfirmationDialog();
      },
      onDismissed: (direction) => _handleDeleteReceipt(receipt.id as String),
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
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  /// Container icon với design đẹp hơn
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Colors.blue[400]!, Colors.blue[600]!],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.3),
                          spreadRadius: 0,
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        Icons.receipt_long,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),

                  const SizedBox(width: 16),

                  /// Cột thông tin với layout cải tiến
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        /// Tên khách hàng với label
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green[50],
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                loc.customer,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green[700],
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        /// Tên khách hàng
                        Text(
                          receipt.customerName.isNotEmpty
                              ? receipt.customerName
                              : loc.retailCustomer,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color:
                                receipt.customerName.isNotEmpty
                                    ? Colors.grey[800]
                                    : Colors.grey[500],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),

                        const SizedBox(height: 8),

                        /// Ngày tháng với icon
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 16,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat(
                                'dd/MM/yyyy HH:mm',
                              ).format(receipt.date),
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        /// Row chứa thông tin tiền và nút action
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            /// Cột thông tin tiền
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                /// Tổng tiền
                                Row(
                                  children: [
                                    Icon(
                                      Icons.attach_money,
                                      size: 16,
                                      color: Colors.green[600],
                                    ),
                                    Text(
                                      _formatCurrency(finalAmount),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green[600],
                                      ),
                                    ),
                                  ],
                                ),

                                /// Tiền trả khách (nếu có)
                                if (change > 0) ...[
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red[50],
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.keyboard_return,
                                          size: 12,
                                          color: Colors.red[600],
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _formatCurrency(change),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.red[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),

                            /// Nút xem chi tiết
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _showReceiptDetails(receipt),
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

                        /// Thông tin số lượng items (optional)
                        if (receipt.items.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange[50],
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.shopping_cart_outlined,
                                  size: 14,
                                  color: Colors.orange[700],
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${receipt.items.length} sản phẩm',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.orange[700],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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

  String _formatCurrency(double amount) {
    return NumberFormat.currency(
      locale: 'vi_VN',
      symbol: '₫',
      decimalDigits: 0,
    ).format(amount);
  }

  void _showCreateReceiptDialog() {
    print(test);
    showDialog(
      context: context,
      builder:
          (context) => ReceiptFormDialog(
            onSubmit: _createReceipt,
            productRepo: _productRepo,
            user: widget.user,
          ),
    );
  }

  Future<void> _createReceipt(Receipt receipt) async {
    try {
      // 1️⃣ Lấy hoặc tạo customer (luôn trả về Customer đầy đủ cả id + onlineId)
      final customer = await _customerRepo.getOrCreateCustomer(
        receipt.customerName,
        receipt.customerPhone,
      );

      if (customer.id == null) {
        throw Exception('Customer không hợp lệ, không thể tạo hóa đơn');
      }

      // 2️⃣ Gán customerId (SQLite) vào receipt
      final newReceipt = receipt.copyWith(customerId: customer.id);
      print(
        'Creating receipt for customerId=${customer.id}, onlineId=${customer.onlineId}, items=${newReceipt.items.length}',
      );

      // 3️⃣ Lưu receipt vào SQLite
      await _receiptService.createReceipt(newReceipt);

      // 4️⃣ Thêm receipt vào history trên server (nếu có onlineId)
      if (customer.onlineId != null) {
        await _customerRepo.addReceiptToHistory(
          customerOnlineId: customer.onlineId!,
          receipt: newReceipt.toJson(),
        );
      }

      // 5️⃣ Reload UI
      await _loadData();

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Tạo hóa đơn thành công')));
      }
    } catch (e, st) {
      print('❌ Error creating receipt: $e');
      print(st);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Lỗi khi tạo hóa đơn: $e')));
      }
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
}
