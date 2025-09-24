import 'package:kioskhome/screens/home/moreOptions_screen.dart';
import 'package:kioskhome/screens/notification/notification_screen.dart';
import 'package:kioskhome/screens/product/products_screen.dart';
import 'package:kioskhome/screens/receipt/receipt_screen.dart';
import 'package:kioskhome/screens/staff/more_option_staff_screen.dart';
import 'package:flutter/material.dart';
import 'package:kioskhome/l10n/app_localizations.dart';
import 'package:kioskhome/models/user.dart';
import 'package:kioskhome/screens/home/overview_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  final User user;

  final void Function(Locale)? onLocaleChange;
  const HomeScreen({super.key, required this.user, this.onLocaleChange});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  Locale _locale = const Locale('vi');

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('languageCode') ?? 'vi';
    setState(() {
      _locale = Locale(langCode);
    });
  }

  Future<void> _changeLanguage(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('languageCode', locale.languageCode);
    if (widget.onLocaleChange != null) {
      widget.onLocaleChange!(locale);
    }
    setState(() {
      _locale = locale;
    });
  }

  @override
  void initState() {
    super.initState();
    _loadLocale();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    List<Widget> widgetOptions;
    List<BottomNavigationBarItem> navItems;

    if (widget.user.role == 'admin') {
      widgetOptions = [
        OverviewScreen(
          onLocaleChange: widget.onLocaleChange,
          user: widget.user,
        ),
        ReceiptScreen(onLocaleChange: widget.onLocaleChange, user: widget.user),
        ProductsScreen(
          onLocaleChange: widget.onLocaleChange,
          user: widget.user,
        ),
        NotificationScreen(onLocaleChange: widget.onLocaleChange),
        MoreoptionsScreen(
          onLocaleChange: widget.onLocaleChange,
          user: widget.user,
        ),
      ];
      navItems = [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: loc.overview),
        BottomNavigationBarItem(icon: Icon(Icons.receipt), label: loc.invoice),
        BottomNavigationBarItem(
          icon: Icon(Icons.inventory),
          label: loc.inventory,
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.notifications),
          label: loc.notification,
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.more_horiz),
          label: loc.moreOptionsTitle,
        ),
      ];
    } else {
      widgetOptions = [
        ReceiptScreen(onLocaleChange: widget.onLocaleChange, user: widget.user),
        ProductsScreen(
          onLocaleChange: widget.onLocaleChange,
          user: widget.user,
        ),
        NotificationScreen(onLocaleChange: widget.onLocaleChange),
        MoreoptionsStaffScreen(
          onLocaleChange: widget.onLocaleChange,
          user: widget.user,
        ),
      ];
      navItems = [
        BottomNavigationBarItem(icon: Icon(Icons.receipt), label: loc.invoice),
        BottomNavigationBarItem(
          icon: Icon(Icons.inventory),
          label: loc.inventory,
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.notifications),
          label: loc.notification,
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.more_horiz),
          label: loc.moreOptionsTitle,
        ),
      ];
    }

    return Scaffold(
      body: Center(child: widgetOptions[_selectedIndex]),
      bottomNavigationBar: BottomNavigationBar(
        items: navItems,
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
