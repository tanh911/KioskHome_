import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:kioskhome/l10n/app_localizations.dart';
import 'package:kioskhome/models/shop.dart';
import 'package:kioskhome/models/user.dart';
import 'package:kioskhome/partApp/appBar.dart';
import 'package:kioskhome/repository/shop_repository.dart';
import 'package:kioskhome/screens/home/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'shop_services.dart';

final String? apiUrl = dotenv.env['API_URL'];

class ShopRouter extends StatefulWidget {
  final User user;
  final String token; // JWT token lấy sau login
  final void Function(Locale)? onLocaleChange;
  const ShopRouter({
    super.key,
    required this.user,
    required this.token,
    this.onLocaleChange,
  });

  @override
  State<ShopRouter> createState() => _ShopRouterState();
}

class _ShopRouterState extends State<ShopRouter> {
  Locale _locale = const Locale('vi');
  late ShopService shopService;
  late ShopRepository shopRepository;
  List<Shop> _shops = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    shopService = ShopService(
      repository: ShopRepository(
        userId: widget.user.id ?? '',
        apiUrl: apiUrl!,
        token: widget.token,
      ),
    );
    _loadShops();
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

  Future<void> _loadShops() async {
    try {
      final shops = await shopService.getShops();
      print(shops);
      if (!mounted) return;
      setState(() {
        _shops = shops;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể tải danh sách cửa hàng.')),
      );
    }
  }

  void _createShopDialog() {
    final nameController = TextEditingController();
    final addressController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final loc = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Tạo cửa hàng"),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: "Tên cửa hàng",
                      ),
                      validator:
                          (value) =>
                              value == null || value.trim().isEmpty
                                  ? "Tên cửa hàng không được để trống"
                                  : null,
                    ),
                    TextFormField(
                      controller: addressController,
                      decoration: const InputDecoration(labelText: "Địa chỉ"),
                      validator:
                          (value) =>
                              value == null || value.trim().isEmpty
                                  ? "Địa chỉ không được để trống"
                                  : null,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text("Hủy"),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  try {
                    final newShop = await shopService.createShop(
                      nameController.text.trim(),
                      addressController.text.trim(),
                    );
                    if (!mounted) return;
                    setState(() => _shops.add(newShop));
                    Navigator.pop(context);
                  } catch (e) {
                    if (!mounted) return;
                    final msg =
                        e.toString().contains("403")
                            ? loc
                                .plan // nap tien
                            : loc.tryagain; // khong the tao , vui long thu lai
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(msg)));
                  }
                },
                child: const Text("Tạo"),
              ),
            ],
          ),
    );
  }

  Future<void> _deleteShop(Shop shop) async {
    final loc = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text("Xoá cửa hàng"),
            content: Text("Bạn có chắc muốn xoá '${shop.shopName}'?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Huỷ"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text("Xoá"),
              ),
            ],
          ),
    );

    if (confirm == true) {
      try {
        await shopService.deleteShop(
          shop.id,
        ); // cần implement trong ShopService
        if (!mounted) return;
        setState(() {
          _shops.removeWhere((s) => s.id == shop.id);
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Đã xoá cửa hàng.")));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(loc.tryagain)), // "Vui lòng thử lại"
        );
      }
    }
  }

  void _updateShopDialog(Shop shop) {
    final nameController = TextEditingController(text: shop.shopName);
    final addressController = TextEditingController(text: shop.address ?? "");
    final formKey = GlobalKey<FormState>();
    final loc = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Cập nhật cửa hàng"),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: "Tên cửa hàng",
                      ),
                      validator:
                          (value) =>
                              value == null || value.trim().isEmpty
                                  ? "Tên cửa hàng không được để trống"
                                  : null,
                    ),
                    TextFormField(
                      controller: addressController,
                      decoration: const InputDecoration(labelText: "Địa chỉ"),
                      validator:
                          (value) =>
                              value == null || value.trim().isEmpty
                                  ? "Địa chỉ không được để trống"
                                  : null,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Huỷ"),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  try {
                    final updated = await shopService.updateShop(
                      shop.id!,
                      nameController.text.trim(),
                      addressController.text.trim(),
                    );
                    if (!mounted) return;
                    setState(() {
                      final idx = _shops.indexWhere((s) => s.id == shop.id);
                      if (idx != -1) _shops[idx] = updated;
                    });
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Đã cập nhật cửa hàng.")),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(loc.tryagain)));
                  }
                },
                child: const Text("Lưu"),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final subPlan = widget.user.subscription?['plan'] ?? 'free'; // check plan

    return Scaffold(
      appBar: MinimalAppBar(title: Text(loc.stores)),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                itemCount: _shops.length + 1,
                itemBuilder: (context, index) {
                  if (index == _shops.length) {
                    // ✅ Only show "Add Store" if not free
                    if (subPlan != "free") {
                      return Card(
                        margin: const EdgeInsets.all(8),
                        child: ListTile(
                          leading: const Icon(Icons.add, color: Colors.green),
                          title: Text(loc.addStore),
                          onTap: _createShopDialog,
                        ),
                      );
                    } else {
                      return Card(
                        margin: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(
                                Icons.add,
                                color: Colors.green,
                              ),
                              title: Text(loc.addStore),
                              onTap: _createShopDialog,
                            ),
                            const Divider(
                              height: 1,
                            ), // optional, separates the tiles
                            ListTile(
                              leading: const Icon(
                                Icons.lock,
                                color: Colors.grey,
                              ),
                              title: Text(
                                loc.plan,
                              ), // "You can only create 1 shop with Free plan"
                              subtitle: Text(
                                loc.plan, // ví dụ: "Gói miễn phí chỉ tạo được 1 cửa hàng"
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder:
                                      (context) => AlertDialog(
                                        title: Text("Nâng cấp gói"),
                                        content: Text(
                                          "Bạn đang dùng gói Free. Chỉ có thể tạo 1 cửa hàng.\n\nHãy nâng cấp để mở thêm.",
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed:
                                                () => Navigator.pop(context),
                                            child: Text("Đóng"),
                                          ),
                                          ElevatedButton(
                                            onPressed: () {
                                              Navigator.pop(context);
                                            },
                                            child: Text("Nâng cấp ngay"),
                                          ),
                                        ],
                                      ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    }
                  }

                  final shop = _shops[index];
                  return Card(
                    margin: const EdgeInsets.all(8),
                    child: ListTile(
                      leading: const Icon(Icons.store, color: Colors.blue),
                      title: Text(
                        shop.shopName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(shop.address ?? loc.noAdress),
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => HomeScreen(
                                  user: widget.user,
                                  onLocaleChange: _changeLanguage,
                                ),
                          ),
                        );
                      },
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            _updateShopDialog(shop);
                          } else if (value == 'delete') {
                            _deleteShop(shop);
                          }
                        },
                        itemBuilder:
                            (context) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: ListTile(
                                  leading: Icon(Icons.edit, color: Colors.blue),
                                  title: Text("Sửa"),
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: ListTile(
                                  leading: Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  title: Text("Xoá"),
                                ),
                              ),
                            ],
                      ),
                    ),
                  );
                },
              ),
    );
  }
}
