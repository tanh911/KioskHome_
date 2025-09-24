import 'package:kioskhome/data/saleData.dart';
import 'package:flutter/material.dart';
import 'package:kioskhome/data/saleData.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kioskhome/l10n/app_localizations.dart';

class TimeChartSelector extends StatefulWidget {
  final List<SalesData> dailyData;
  final List<SalesData> weeklyData;
  final List<SalesData> monthlyData;
  final void Function(Locale)? onLocaleChange;
  const TimeChartSelector({
    super.key,
    required this.dailyData,
    required this.weeklyData,
    required this.monthlyData,
    this.onLocaleChange,
  });

  @override
  _TimeChartSelectorState createState() => _TimeChartSelectorState();
}

class _TimeChartSelectorState extends State<TimeChartSelector>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Locale _locale = const Locale('vi');
  late PageController _pageController;
  int _currentIndex = 0;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _pageController = PageController();

    // Đồng bộ TabController và PageController
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        _pageController.animateToPage(
          _tabController.index,
          duration: Duration(milliseconds: 300),
          curve: Curves.ease,
        );
      }
    });

    _pageController.addListener(() {
      // Đảm bảo tab được chọn đúng khi kéo PageView
      if (_tabController.index != _pageController.page!.round()) {
        _tabController.animateTo(_pageController.page!.round());
      }
    });
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('languageCode') ?? 'vi';
    setState(() {
      _locale = Locale(langCode);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  List<SalesData> filterRecentData(List<SalesData> data, String period) {
    final now = DateTime.now();

    switch (period) {
      case 'day':
        return data
            .where((e) => e.date.isAfter(now.subtract(Duration(days: 5))))
            .toList();
      case 'week':
        final recentWeeks = <int, SalesData>{};
        for (var item in data.reversed) {
          final week = getWeekKey(item.date);
          if (!recentWeeks.containsKey(week)) {
            recentWeeks[week] = item;
          }
          if (recentWeeks.length >= 5) break;
        }
        return recentWeeks.values.toList().reversed.toList();
      case 'month':
        final recentMonths = <String, SalesData>{};
        for (var item in data.reversed) {
          final monthKey = "${item.date.month}-${item.date.year}";
          if (!recentMonths.containsKey(monthKey)) {
            recentMonths[monthKey] = item;
          }
          if (recentMonths.length >= 5) break;
        }
        return recentMonths.values.toList().reversed.toList();
      default:
        return data;
    }
  }

  // Trợ giúp lấy tuần tính theo năm
  int getWeekKey(DateTime date) {
    final firstDay = DateTime(date.year, 1, 1);
    return ((date.difference(firstDay).inDays) / 7).floor() + date.year * 100;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      children: [
        // Thanh chọn tab
        TabBar(
          controller: _tabController,
          onTap: (index) {
            _pageController.animateToPage(
              index,
              duration: Duration(milliseconds: 300),
              curve: Curves.ease,
            );
          },
          tabs: [
            Tab(text: loc.date),
            Tab(text: loc.week),
            Tab(text: loc.month),
          ],
          labelColor: Colors.blue,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.blue,
        ),

        // Khu vực hiển thị biểu đồ (có thể gạt sang)
        SizedBox(
          height: 300,
          child: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
              _tabController.animateTo(index);
            },
            children: [
              SalesChart(
                data: filterRecentData(widget.dailyData, 'day'),
                period: 'day',
              ),
              SalesChart(
                data: filterRecentData(widget.weeklyData, 'week'),
                period: 'week',
              ),
              SalesChart(
                data: filterRecentData(widget.monthlyData, 'month'),
                period: 'month',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
