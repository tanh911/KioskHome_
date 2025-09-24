import 'package:flutter/material.dart';
import 'package:kioskhome/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:kioskhome/screens/local_provider.dart';

class SettingsScreen extends StatefulWidget {
  final void Function(Locale) onLocaleChange;

  const SettingsScreen({Key? key, required this.onLocaleChange})
    : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Locale? _selectedLocale;
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    setState(() {
      _appVersion = '${info.version} (${info.buildNumber})';
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selectedLocale ??= Localizations.localeOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.appSettings),
        backgroundColor: theme.colorScheme.surface,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 1,
      ),
      body:
          _selectedLocale == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  // --- Language Section ---
                  Text(
                    loc.language,
                    style: theme.textTheme.titleMedium!.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 1,
                    child: Column(
                      children: [
                        RadioListTile<Locale>(
                          title: Text(loc.vietnamese),
                          value: const Locale('vi'),
                          groupValue: _selectedLocale,
                          onChanged: _handleLocaleChange,
                        ),
                        const Divider(height: 0),
                        RadioListTile<Locale>(
                          title: Text(loc.english),
                          value: const Locale('en'),
                          groupValue: _selectedLocale,
                          onChanged: _handleLocaleChange,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // --- Info & Feedback Section ---
                  Text(
                    loc.moreOptionsTitle,
                    style: theme.textTheme.titleMedium!.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 1,
                    child: Column(
                      children: [
                        _buildSettingTile(
                          icon: Icons.policy,
                          text: loc.privacyPolicy,
                          onTap: () {
                            showDialog(
                              context: context,
                              builder:
                                  (context) => AlertDialog(
                                    title: Text(loc.privacyPolicy),
                                    content: SingleChildScrollView(
                                      child: Text(
                                        Localizations.localeOf(
                                                  context,
                                                ).languageCode ==
                                                'vi'
                                            ? "Chúng tôi tôn trọng quyền riêng tư của bạn. Ứng dụng chỉ thu thập "
                                                "những thông tin cần thiết để cung cấp các tính năng quản lý cửa hàng, "
                                                "như thông tin tài khoản, dữ liệu cửa hàng và lịch sử giao dịch.\n\n"
                                                "Dữ liệu của bạn sẽ không được bán hoặc chia sẻ cho bên thứ ba, "
                                                "ngoại trừ các dịch vụ cần thiết (ví dụ: thanh toán, lưu trữ đám mây).\n\n"
                                                "Bạn có quyền yêu cầu xóa dữ liệu của mình bất kỳ lúc nào.\n\n"
                                                "Mọi thắc mắc xin vui lòng liên hệ: dekioskhome@gmail.com"
                                            : "We respect your privacy. The app only collects the information "
                                                "necessary to provide store management features, such as your account "
                                                "details, store data, and purchase history.\n\n"
                                                "Your data will not be sold or shared with third parties except for "
                                                "essential services (e.g., payment processing, cloud storage).\n\n"
                                                "You have the right to request deletion of your data at any time.\n\n"
                                                "For questions, please contact us at: dekioskhome@gmail.com",
                                        style: const TextStyle(
                                          fontSize: 14,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text("OK"),
                                      ),
                                    ],
                                  ),
                            );
                          },
                        ),
                        _divider(),
                        _buildSettingTile(
                          icon: Icons.description,
                          text: loc.termsOfService,
                          onTap: () {
                            // TODO: Terms of service screen
                          },
                        ),
                        _divider(),
                        _buildSettingTile(
                          icon: Icons.feedback,
                          text: loc.sendFeedback,
                          onTap: () {
                            // TODO: Feedback form
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // --- App Version ---
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 1,
                    child: ListTile(
                      leading: const Icon(
                        Icons.info_outline,
                        color: Colors.blueGrey,
                      ),
                      title: Text(loc.appVersion),
                      subtitle: Text(_appVersion),
                    ),
                  ),
                ],
              ),
    );
  }

  Widget _divider() => const Divider(height: 0, indent: 56);

  Widget _buildSettingTile({
    required IconData icon,
    required String text,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.blueGrey),
      title: Text(text),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  void _handleLocaleChange(Locale? value) {
    if (value != null && value != _selectedLocale) {
      setState(() => _selectedLocale = value);
      widget.onLocaleChange(value);
      Provider.of<LocaleProvider>(context, listen: false).setLocale(value);
    }
  }
}
