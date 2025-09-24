import 'package:kioskhome/models/product.dart';
import 'package:kioskhome/models/receipt.dart';
import 'package:kioskhome/models/user.dart';
import 'package:kioskhome/partApp/appBar.dart';
import 'package:kioskhome/repository/customer_repository.dart';
import 'package:kioskhome/repository/notification_repository.dart';
import 'package:kioskhome/repository/product_repository.dart';
import 'package:kioskhome/repository/receipt_repository.dart';
import 'package:kioskhome/screens/note_screen.dart';
import 'package:kioskhome/screens/notification/notification_screen.dart';
import 'package:kioskhome/utils/functionHelper.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kioskhome/data/saleData.dart';
import 'package:kioskhome/data/timeChartSelector.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kioskhome/l10n/app_localizations.dart';

const IPURL = "192.168.0.184";

class OverviewScreen extends StatefulWidget {
  final void Function(Locale)? onLocaleChange;
  const OverviewScreen({super.key, this.onLocaleChange, required User user});

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}
// ... các import và class OverviewScreen như cũ ...

class _OverviewScreenState extends State<OverviewScreen> {
  int countReceipt = 0;
  Locale _locale = const Locale('vi');
  String amountOfAllReceipt = "";
  late ReceiptRepository _receiptRepository;
  late final CustomerRepository _customerRepository;
  final NotificationRepository _notificationRepository =
      NotificationRepository();
  final ProductRepository _productRepository = ProductRepository();
  final helper = FunctionHelper();
  late Future<List<Receipt>> receiptFuture;
  DateTime? _startDate; // Khởi tạo mặc định hoặc để null và xử lý
  DateTime? _endDate; // Khởi tạo mặc định hoặc để null và xử lý
  Map<DateTime, double> totalByDate = {};
  List<SalesData> dailyData = [];
  List<SalesData> weeklyData = [];
  List<SalesData> monthlyData = [];
  int countCustomer = 0;
  int unreadCount = 0;
  String content = '';
  @override
  void initState() {
    super.initState();
    _receiptRepository = ReceiptRepository();
    _customerRepository = CustomerRepository();
    _loadUnreadCount();
    _setAndLoadData(); // Gọi để thiết lập ngày mặc định và tải dữ liệu
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('languageCode') ?? 'vi';
    setState(() {
      _locale = Locale(langCode);
    });
  }

  Future<void> _loadUnreadCount() async {
    final count = await _notificationRepository.getUnreadNotificationCount();
    setState(() {
      unreadCount = count;
    });
  }

  Future<int> _fetchCustomerCount() async {
    // Đảm bảo _startDate và _endDate đã có giá trị trước khi gọi
    if (_startDate == null || _endDate == null) {
      // Xử lý trường hợp ngày chưa được chọn, ví dụ: trả về 0 hoặc ném lỗi
      return 0;
    }
    final count = await _customerRepository.loadCustomerCount(
      _startDate!, // Sử dụng _startDate đã có trong state
      _endDate!, // Sử dụng _endDate đã có trong state
    );
    return count;
  }

  Future<void> _pickStartDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      setState(() {
        _startDate = DateTime.utc(
          date.year,
          date.month,
          date.day,
        ); // Lưu trữ dưới dạng UTC
      });
      _loadReceipts(); // Tải lại dữ liệu khi ngày thay đổi
    }
  }

  Future<void> _pickEndDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate:
          _startDate ??
          DateTime(2000), // Đảm bảo ngày kết thúc sau ngày bắt đầu
      lastDate: DateTime.now(),
    );
    if (date != null) {
      setState(() {
        _endDate = DateTime.utc(
          date.year,
          date.month,
          date.day,
          23,
          59,
          59,
        ); // Kết thúc vào cuối ngày
      });
      _loadReceipts(); // Tải lại dữ liệu khi ngày thay đổi
    }
  }

  void _setAndLoadData() {
    // Nếu _startDate hoặc _endDate chưa được chọn, thiết lập mặc định 7 ngày gần nhất
    if (_startDate == null || _endDate == null) {
      final now = DateTime.now().toUtc();
      _endDate = DateTime.utc(
        now.year,
        now.month,
        now.day,
        23,
        59,
        59,
      ); // Cuối ngày hôm nay
      _startDate = _endDate!.subtract(
        const Duration(days: 6),
      ); // 7 ngày trước (tính cả hôm nay)
    }
    _loadReceipts();
  }

  void _loadReceipts() async {
    try {
      final receipts = await _receiptRepository.getAllReceiptsWithItems();

      // 1. Lọc dữ liệu theo range ngày đã chọn (hoặc mặc định)
      final filteredReceipts = receipts.where((r) {
        if (_startDate == null || _endDate == null) {
          return false;
        }
        // Chú ý: r.date nên được chuẩn hóa sang UTC hoặc so sánh an toàn
        // Giả sử r.date cũng là UTC hoặc đã được chuẩn hóa để so sánh
        final receiptDate = DateTime.utc(r.date.year, r.date.month, r.date.day);
        return receiptDate.isAtSameMomentAs(_startDate!) ||
            receiptDate.isAfter(_startDate!) &&
                receiptDate.isAtSameMomentAs(_endDate!) ||
            receiptDate.isBefore(_endDate!.add(const Duration(seconds: 1)));
      }).toList();

      // 2. Thống kê
      final totalCount = filteredReceipts.length;
      final totalAmount = filteredReceipts.fold(
        0.0,
        (sum, r) => sum + (r.totalAmount ?? 0),
      );

      final fetchedCustomerCount = await _fetchCustomerCount();
      // 3. Tạo dữ liệu biểu đồ theo period TỪ DỮ LIỆU ĐÃ LỌC
      final daily = _groupByPeriod(filteredReceipts, 'day');
      final weekly = _groupByPeriod(filteredReceipts, 'week');
      final monthly = _groupByPeriod(filteredReceipts, 'month');

      // 4. Giới hạn số lượng điểm dữ liệu hiển thị trên biểu đồ (ví dụ: 7 ngày, 5 tuần, 5 tháng)
      //    Điều này giúp biểu đồ không quá dày đặc.
      final dailyList = _limitRecent(daily, 7);
      final weeklyList = _limitRecent(weekly, 4);
      final monthlyList = _limitRecent(monthly, 5);

      setState(() {
        countCustomer = fetchedCustomerCount;
        countReceipt = totalCount;
        amountOfAllReceipt = NumberFormat.currency(
          locale: 'vi_VN',
          symbol: '₫',
          decimalDigits: 0,
        ).format(totalAmount);

        // Chuyển đổi Map thành List<SalesData>
        dailyData = dailyList
            .map((e) => SalesData(e.key, e.value, period: 'day'))
            .toList();
        weeklyData = weeklyList
            .map((e) => SalesData(e.key, e.value, period: 'week'))
            .toList();
        monthlyData = monthlyList
            .map((e) => SalesData(e.key, e.value, period: 'month'))
            .toList();
      });
    } catch (e, stack) {
      debugPrint('Lỗi khi load receipts: $e\n$stack');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi khi tải dữ liệu: ${e.toString()}')),
      );
    }
  }

  // Hàm này vẫn giữ nguyên trong OverviewScreen
  List<MapEntry<DateTime, double>> _limitRecent(
    Map<DateTime, double> dataMap,
    int limit,
  ) {
    final sortedEntries = dataMap.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key)); // Mới nhất trước
    return sortedEntries
        .take(limit)
        .toList()
        .reversed
        .toList(); // Trả về theo thứ tự cũ -> mới
  }

  DateTime _getStartOfWeek(DateTime date) {
    // Dart's weekday starts from 1 (Monday) to 7 (Sunday)
    int weekday = date.weekday;
    // Subtract (weekday - 1) days to get to Monday
    DateTime startOfWeek = date.subtract(Duration(days: weekday - 1));
    // Normalize to UTC start of the day
    return DateTime.utc(startOfWeek.year, startOfWeek.month, startOfWeek.day);
  }

  // Helper function to get the start of the month
  DateTime _getStartOfMonth(DateTime date) {
    // Normalize to UTC start of the month (first day of the month)
    return DateTime.utc(date.year, date.month, 1);
  }

  // Hàm này vẫn giữ nguyên trong OverviewScreen
  Map<DateTime, double> _groupByPeriod(List<Receipt> receipts, String period) {
    final result = <DateTime, double>{};

    for (final r in receipts) {
      late DateTime key;
      switch (period) {
        case 'week':
          key = _getStartOfWeek(r.date);
          break;
        case 'month':
          key = _getStartOfMonth(r.date);
          break;
        default: // day
          key = DateTime.utc(r.date.year, r.date.month, r.date.day);
      }
      result[key] = (result[key] ?? 0) + (r.totalAmount ?? 0);
    }

    // --- Bổ sung logic điền ngày/tuần/tháng thiếu ---

    // Lấy thời điểm hiện tại và thời điểm 7 ngày/4 tuần/5 tháng trước
    final now = DateTime.now().toUtc(); // Sử dụng UTC để nhất quán
    final int limit = period == 'day'
        ? 7
        : (period == 'week' ? 4 : 5); // Lấy giới hạn từ bạn

    for (int i = 0; i < limit; i++) {
      DateTime currentPeriodStart;
      if (period == 'day') {
        currentPeriodStart = DateTime.utc(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: limit - 1 - i));
      } else if (period == 'week') {
        // Calculate the start of the week for `limit` weeks ago
        DateTime targetDate = now.subtract(Duration(days: (limit - 1 - i) * 7));
        currentPeriodStart = _getStartOfWeek(targetDate);
      } else {
        // month
        // Calculate the start of the month for `limit` months ago
        DateTime targetDate = DateTime(
          now.year,
          now.month - (limit - 1 - i),
          1,
        );
        currentPeriodStart = _getStartOfMonth(targetDate);
      }
      result.putIfAbsent(currentPeriodStart, () => 0.0);
    }

    // --- Kết thúc phần bổ sung ---

    return result;
  }

  Widget _buildDateButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.calendar_today, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 14)),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return _buildCard(
      height: 100,
      child: Row(children: children),
      label: '',
    );
  }

  Widget _buildInfoItem(String title, String value) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(left: 16, top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title),
            Text(
              value,
              style: const TextStyle(
                color: Colors.blue,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  _buildCard({
    required Widget child,
    required String label, // tên hiển thị ở góc
    double? height,
    EdgeInsets? padding,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        padding: padding ?? const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(2, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Nội dung chính
            Positioned.fill(
              child: Align(alignment: Alignment.topLeft, child: child),
            ),

            // Label ở góc dưới phải
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Colors.black54,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog() {
    final controller = TextEditingController(text: content);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chỉnh sửa nội dung'),
        content: TextField(
          controller: controller,
          maxLines: null,
          decoration: const InputDecoration(hintText: 'Nhập nội dung mới'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                content = controller.text.trim();
              });
              Navigator.pop(context);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: MinimalAppBar(
        title: const Text('kioskhome'),
        leading: Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.notifications, color: Colors.white),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationScreen()),
                );
                _loadUnreadCount();
              },
            ),
            if (unreadCount > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  child: Text(
                    '$unreadCount',
                    style: const TextStyle(color: Colors.white, fontSize: 10),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
        actions: [],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Date Picker
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildDateButton(
                  label: _startDate == null
                      ? 'Chọn ngày bắt đầu'
                      : DateFormat('dd/MM/yyyy').format(_startDate!),
                  onPressed: _pickStartDate,
                ),
                const SizedBox(width: 16),
                _buildDateButton(
                  label: _endDate == null
                      ? 'Chọn ngày kết thúc'
                      : DateFormat('dd/MM/yyyy').format(_endDate!),
                  onPressed: _pickEndDate,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Thống kê nhanh
            _buildInfoCard([
              _buildInfoItem(
                '$countReceipt ${loc.invoice}',
                amountOfAllReceipt,
              ),
              _buildInfoItem('${loc.countCustomer}', '$countCustomer'),
            ]),

            const SizedBox(height: 16),

            // Biểu đồ thời gian
            _buildCard(
              height: 380,
              label: '',
              child: TimeChartSelector(
                dailyData: dailyData,
                weeklyData: weeklyData,
                monthlyData: monthlyData,
              ),
            ),

            const SizedBox(height: 16),

            // Sản phẩm bán chạy
            _buildCard(
              height: 100,
              padding: const EdgeInsets.all(12),
              label: 'Top sản phẩm',
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _productRepository.getTopSellingProducts(limit: 1),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Text('Lỗi khi tải sản phẩm bán chạy');
                  }

                  final bestProduct = snapshot.data?.firstOrNull;
                  return Row(
                    children: [
                      const Icon(Icons.star, color: Colors.orange),
                      const SizedBox(width: 8),
                      Expanded(
                        child: bestProduct != null
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '🔥 Sản phẩm bán chạy: ${bestProduct['productName']}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.orange[800],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Đã bán: ${bestProduct['totalSold']} cái',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                ],
                              )
                            : const Text('Chưa có dữ liệu bán hàng'),
                      ),
                    ],
                  );
                },
              ),
            ),
            SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Ô 1: Sản phẩm sắp hết hàng
                _buildCard(
                  height: 100,
                  padding: const EdgeInsets.all(12),
                  label: 'Lưu ý',
                  child: FutureBuilder<List<Product>>(
                    future: _productRepository.getLowStockProducts(5),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return const Text('Lỗi khi tải dữ liệu');
                      }

                      final products = snapshot.data ?? [];
                      if (products.isEmpty) {
                        return const Text('✅ Tất cả sản phẩm còn đủ hàng');
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '🛒 Sắp hết hàng',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...products.map(
                            (p) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '- ${p.productName} (còn ${p.productStock})',
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // Ô 2: Mục tiêu tháng
                _buildCard(
                  padding: const EdgeInsets.all(12),
                  height: 120,
                  label: 'Ghi chú',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NoteEditScreen(
                          initialContent: content,
                          onSave: (newContent) {
                            setState(() {
                              content = newContent;
                            });
                          },
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(content),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
