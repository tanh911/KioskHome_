import 'package:kioskhome/l10n/app_localizations.dart';
import 'package:kioskhome/models/user.dart';
import 'package:kioskhome/partApp/appBar.dart';
import 'package:kioskhome/screens/customer/customer_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/login_screen.dart';

class MoreoptionsStaffScreen extends StatefulWidget {
  final void Function(Locale)? onLocaleChange;
  const MoreoptionsStaffScreen({
    super.key,
    this.onLocaleChange,
    required User user,
  });

  @override
  State<MoreoptionsStaffScreen> createState() => _MoreoptionsScreenState();
}

class _MoreoptionsScreenState extends State<MoreoptionsStaffScreen> {
  void _logoutPressButton(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(loc.logoutConfirmTitle),
        content: Text(loc.logoutConfirmContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(loc.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(loc.logout, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('token');
        debugPrint('Token removed');

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      } catch (e) {
        debugPrint('Logout error: $e');
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${loc.logoutFailed}: $e')));
      }
    }
  }

  void _ListOfCustomerButton(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    try {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const CustomerScreen()),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.customerList)));
    }
  }

  void _onButtonPressed(BuildContext context, String buttonName) {
    debugPrint('$buttonName pressed');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$buttonName ${AppLocalizations.of(context)!.buttonPressed}',
        ),
      ),
    );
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
                Colors.green,
                () => _ListOfCustomerButton(context),
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                context,
                loc.calculator,
                Icons.calculate,
                Colors.orange,
                () => _onButtonPressed(context, loc.calculator),
              ),
              const SizedBox(height: 16),
              _buildActionButton(
                context,
                loc.appSettings,
                Icons.settings,
                Colors.blueGrey,
                () => _onButtonPressed(context, loc.appSettings),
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
