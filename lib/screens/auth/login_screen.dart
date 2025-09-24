import 'dart:convert';

import 'package:kioskhome/models/user.dart';
import 'package:kioskhome/partApp/appBar.dart';
import 'package:kioskhome/screens/auth/register_screen.dart';
import 'package:kioskhome/screens/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:kioskhome/screens/shop/shop_select_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _agreed = false;
  String _message = '';
  bool _isLoading = false;
  bool _isPasswordVisible = false; // <-- Thêm biến trạng thái này
  String? _apiUrl;
  @override
  void initState() {
    super.initState();
    //dotenv.load(fileName: ".env");
    _apiUrl = dotenv.env['API_URL'];
  }

  Future<void> _checkAgreement() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool agreed = prefs.getBool('agreedTerms') ?? false;

    if (!agreed) {
      _showTermsDialog();
    }
  }

  void _showTermsDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // Không thể tắt bằng cách chạm ngoài
      builder: (context) {
        return AlertDialog(
          title: Text('Điều khoản & Chính sách bảo mật'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Trước khi tiếp tục, vui lòng đọc và đồng ý với Điều khoản sử dụng và Chính sách bảo mật.',
                ),
                SizedBox(height: 10),
                GestureDetector(
                  onTap: () async {},
                  child: Text(
                    'Điều khoản sử dụng',
                    style: TextStyle(
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () async {},
                  child: Text(
                    'Chính sách bảo mật',
                    style: TextStyle(
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                // Người dùng từ chối -> thoát app
                Navigator.of(context).pop();
              },
              child: Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                // Đồng ý -> lưu trạng thái và đóng popup
                SharedPreferences prefs = await SharedPreferences.getInstance();
                await prefs.setBool('agreedTerms', true);
                Navigator.of(context).pop();
              },
              child: Text('Đồng ý'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      setState(() {
        _message = 'Vui lòng nhập đầy đủ tên người dùng và mật khẩu.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _message = '';
    });

    try {
      final response = await http.post(
        Uri.parse("$_apiUrl/auth/login"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"username": username, "password": password}),
      );
      print(response.statusCode);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        //admin 123
        //staff 123
        final String token = data['accessToken'] ?? '';
        final userJson = data['user'];
        final user = User.fromJson(userJson);
        final role = user.role;
        user.token = token; // gán token cho user
        user.subscription = userJson['subscription'];

        //print("1231231 ${user.subscription}");
        print('role cura ng dang nhap ${role}');
        print(userJson);
        print(user.subscription);
        print(user.storeId);
        // Lưu token nếu cần dùng sau:
        // SharedPreferences prefs = await SharedPreferences.getInstance();
        // await prefs.setString('token', token);

        // Điều hướng theo vai trò:
        if (role == 'admin') {
          // chuyển đến màn hình admin
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Đăng nhập thành công! Chào ${user.username}.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pushReplacement(
            context,
            //MaterialPageRoute(builder: (context) => HomeScreen(user: user)),
            MaterialPageRoute(
              builder: (context) => ShopRouter(user: user, token: token),
            ),
          );
        } else if (role == 'staff') {
          // chuyển đến màn hình nhân viên
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Đăng nhập thành công! Chào ${user.username}.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pushReplacement(
            context,
            //MaterialPageRoute(builder: (context) => HomeScreen(user: user)),
            MaterialPageRoute(
              builder: (context) => ShopRouter(user: user, token: token),
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _message = 'Đã xảy ra lỗi: $e';
        print(e);
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _handleRegister() {
    // Điều hướng sang màn hình đăng ký hoặc xử lý logic tại đây
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RegisterScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MinimalAppBar(
        title: const Text(
          'KioskHome',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock_person, size: 100, color: Colors.blue),
              const SizedBox(height: 30),
              TextField(
                controller: _usernameController,
                decoration: InputDecoration(
                  labelText: 'Tên người dùng',
                  hintText: 'Nhập tên đăng nhập',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  prefixIcon: const Icon(Icons.person, color: Colors.blue),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 15,
                    horizontal: 20,
                  ),
                ),
                keyboardType: TextInputType.text,
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: 'Mật khẩu',
                  hintText: 'Nhập mật khẩu của bạn',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  prefixIcon: const Icon(Icons.lock, color: Colors.blue),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isPasswordVisible
                          ? Icons.visibility
                          : Icons.visibility_off,
                      color: Colors.grey, // Đặt màu cho icon để dễ nhìn
                    ),
                    onPressed: () {
                      setState(() {
                        _isPasswordVisible =
                            !_isPasswordVisible; // Đảo ngược trạng thái
                      });
                    },
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 15,
                    horizontal: 20,
                  ),
                ),
                obscureText:
                    !_isPasswordVisible, // <-- Sử dụng biến trạng thái ở đây
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _isLoading ? null : _handleLogin,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  elevation: 5,
                ),
                child:
                    _isLoading
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                        : const Text(
                          'ĐĂNG NHẬP',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
              ),

              const SizedBox(height: 30),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _isLoading ? null : _handleRegister,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  backgroundColor:
                      Colors.green, // màu khác để phân biệt với nút đăng nhập
                  foregroundColor: Colors.white,
                  elevation: 5,
                ),
                child:
                    _isLoading
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                        : const Text(
                          'Đăng ký tài khoản chủ cửa hàng',
                          style: TextStyle(
                            fontSize: 18,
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
}
