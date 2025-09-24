import 'package:kioskhome/models/user.dart';
import 'package:kioskhome/partApp/appBar.dart';
import 'package:kioskhome/screens/auth/login_screen.dart';
import 'package:kioskhome/screens/calculator_screen.dart';
import 'package:kioskhome/screens/customer/customer_screen.dart';
import 'package:kioskhome/screens/settings/settings_screen.dart';
import 'package:kioskhome/screens/shop/shop_select_screen.dart';
import 'package:kioskhome/screens/staff/staff_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kioskhome/l10n/app_localizations.dart';

class MoreoptionsScreen extends StatefulWidget {
  final User user;
  final void Function(Locale)? onLocaleChange;
  const MoreoptionsScreen({super.key, this.onLocaleChange, required this.user});

  @override
  State<MoreoptionsScreen> createState() => _MoreoptionsScreenState();
}

class _MoreoptionsScreenState extends State<MoreoptionsScreen> {
  Locale _locale = const Locale('vi');

  @override
  void initState() {
    super.initState();
    _loadLocale();
  }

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

  Future<void> _logoutPressButton(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(loc.logoutConfirmTitle),
            content: Text(loc.logoutConfirmTitle),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(loc.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  loc.logout,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );

    if (shouldLogout == true) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('token');
        debugPrint('Token đã được xóa khỏi SharedPreferences');

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      } catch (e) {
        debugPrint('Lỗi khi đăng xuất: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${loc.logoutFailed}: ${e.toString()}')),
        );
      }
    }
  }

  void _ListOfCustomerButton(BuildContext context) {
    try {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const CustomerScreen()),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Không thể xem danh sách khách hàng. Vui lòng thử lại sau hoặc từ màn hình có chọn ngày.',
          ),
        ),
      );
      debugPrint(
        'Error: startDate or endDate is null when trying to navigate to CustomerScreen.',
      );
    }
  }

  void _ListOfSettingsButton(BuildContext context) {
    try {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SettingsScreen(onLocaleChange: _changeLanguage),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không có danh sách chỉnh sửa')),
      );
      debugPrint('Error navigating to settings: $e');
    }
  }

  void _ListOfCalculateButton(BuildContext context) {
    try {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => CalculatorScreen()),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Không có máy tính')));
      debugPrint('Error navigating to settings: $e');
    }
  }

  void _ListStaffButton(String buttonName) {
    try {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => StaffScreen()),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không có danh sách nhân viên')),
      );
      debugPrint('Error navigating to settings: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: MinimalAppBar(title: Text(loc.moreOptionsTitle)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildActionButton(
                context,
                loc.customerList,
                Icons.emoji_people,
                Colors.teal.shade400,
                () => _ListOfCustomerButton(context),
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                context,
                loc.staffManagement,
                Icons.people,
                Colors.deepPurple.shade400,
                () => _ListStaffButton(loc.staffManagement),
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                context,
                loc.calculator,
                Icons.calculate,
                Colors.orange.shade400,
                () => _ListOfCalculateButton(context),
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                context,
                loc.stores, // nút mới cho list shop
                Icons.store,
                Colors.blueGrey.shade400,
                () {
                  // Chuyển sang ShopRouter
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) => ShopRouter(
                            user: widget.user,
                            token: widget.user.token!,
                          ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                context,
                loc.appSettings,
                Icons.settings,
                Colors.green.shade600,
                () => _ListOfSettingsButton(context),
              ),
              const SizedBox(height: 30),
              OutlinedButton(
                onPressed: () => _logoutPressButton(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  side: BorderSide(color: Colors.red.shade700, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  foregroundColor: Colors.red.shade700,
                ),
                child: Text(
                  loc.logout,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String text,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 28),
      label: Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 5,
      ),
    );
  }
}
