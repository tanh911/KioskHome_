// main.dart
import 'package:kioskhome/l10n/app_localizations.dart';
import 'package:kioskhome/models/user.dart';
import 'package:kioskhome/providers/product_provider.dart';
import 'package:kioskhome/providers/receipt_provider.dart';
import 'package:kioskhome/screens/auth/login_screen.dart';
import 'package:kioskhome/screens/home/home_screen.dart';
import 'package:kioskhome/screens/home/moreOptions_screen.dart';
import 'package:kioskhome/screens/local_provider.dart';
import 'package:kioskhome/screens/product/product_services.dart';
import 'package:kioskhome/screens/shop/shop_select_screen.dart';
import 'package:kioskhome/services/db_helper.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:provider/provider.dart'; // <--- BẮT BUỘC PHẢI IMPORT
import 'package:kioskhome/repository/product_repository.dart'; // <--- XÁC MINH ĐƯỜNG DẪN NÀY
import 'package:kioskhome/repository/receipt_repository.dart'; // <--- XÁC MINH ĐƯỜNG DẪN NÀY
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Thêm cho lưu ngôn ngữ
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // Thêm cho dotenv
import 'package:kioskhome/repository/customer_repository.dart';
import 'package:kioskhome/screens/receipt/receipt_service.dart'; // Thêm cho

// Màn hình ReceiptScreen của bạn
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  //deleteDatabaseFile();
  await DBHelper.instance.deleteDatabaseFile();
  final prefs = await SharedPreferences.getInstance();
  //tz.initializeTimeZones();
  final savedLocale = prefs.getString('languageCode') ?? 'vi';
  //await NotificationService.init();
  // await NotificationService.showNotification(
  //   title: '📢 Thông báo test',
  //   body: 'Thông báo này hiển thị ngay lập tức!',
  // );
  //await NotificationService.scheduleTestReminder();
  await dotenv.load(fileName: ".env.fe");
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ReceiptProvider>(
          create:
              (_) => ReceiptProvider(
                ReceiptService(
                  receiptRepo: ReceiptRepository(),
                  customerRepo: CustomerRepository(),
                ),
              ),
        ),
        ChangeNotifierProvider<ProductProvider>(
          create:
              (_) => ProductProvider(
                ProductService(productRepo: ProductRepository()),
              ),
        ), // 👈 thêm dấu phẩy ở đây
        Provider<ProductRepository>(create: (_) => ProductRepository()),
        Provider<ReceiptRepository>(create: (_) => ReceiptRepository()),
        ChangeNotifierProvider<LocaleProvider>(create: (_) => LocaleProvider()),
      ],
      child: MyApp(locale: Locale(savedLocale)),
    ),
  );
}

Future<void> deleteDatabaseFile() async {
  final dbPath = await getDatabasesPath();
  final path = join(dbPath, 'pos_app.db'); // tên db bạn đang dùng
  await deleteDatabase(path);
}

class MyApp extends StatefulWidget {
  final Locale locale;
  const MyApp({super.key, required this.locale});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  //late Locale _locale;
  //final TextEditingController _controller = TextEditingController();
  //final List<String> _messages = [];
  @override
  void initState() {
    super.initState();
    //_locale = widget.locale;
    //initSocket();
  }

  void _changeLocale(Locale newLocale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('languageCode', newLocale.languageCode);
    setState(() {
      //_locale = newLocale;
    });
  }

  @override
  Widget build(BuildContext context) {
    final localeProvider = Provider.of<LocaleProvider>(context);
    return MaterialApp(
      title: 'KioskHome',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
      ),
      locale: localeProvider.locale,
      supportedLocales: const [Locale('en'), Locale('vi')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // home: ShopRouter(
      //   //ShopSelectScreen(
      //   user: User(
      //     username: 'yenvi3107@gmail.com',
      //     role: 'admin',
      //     storeId: 'yenvi3107_',
      //   ),
      //   token:
      //       'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpZCI6IjY4ZDJlYWY3ZTlkNTUzZDc0Y2E1MDczZSIsInN0b3JlSWQiOiJ5ZW52aTMxMDdfIiwicm9sZSI6ImFkbWluIiwiaWF0IjoxNzU4NzA2OTI4LCJleHAiOjE3NTg3MTA1Mjh9.VjAvVZ41uNwqIOx_fT1oS7SvRYV8D8Jdq9O61vvYMZE',
      // ),
      home: LoginScreen(), // bat buoc phai vao truoc
      // home: HomeScreen(
      //   user: User(
      //     username: 'yenvi3107@gmail.com',
      //     role: 'admin',
      //     storeId: 'yenvi3107_',
      //   ),
      // ),
      // home: RegisterScreen(),
      // home: MoreoptionsScreen(
      //   user: User(
      //     username: 'anhnguyen09119x@gmail.com',
      //     role: 'admin',
      //     storeId: 'quantaphoa_anhnguyen09119x',
      //   ),
      // ),
    );
  }
}
