import 'dart:convert';
import 'package:kioskhome/partApp/appBar.dart';
import 'package:kioskhome/screens/auth/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  List<Map<String, dynamic>> staffList = [];

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:3000/staff/show'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          staffList = data
              .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
              .where((user) => user['role'] == 'staff') // ✅ lọc nếu cần
              .toList();
        });
      } else {
        throw Exception('Failed to load staff');
      }
    } catch (e) {
      print("Error loading staff: $e");
    }
  }

  Future<void> _goToRegisterStaff() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RegisterScreen()),
    );
    if (result == true) {
      _loadStaff(); // reload nếu đăng ký thành công
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MinimalAppBar(title: const Text('Quản lý')),
      floatingActionButton: FloatingActionButton(
        onPressed: _goToRegisterStaff,
        child: Icon(Icons.add),
        tooltip: 'Thêm nhân viên',
      ),
      body: ListView.builder(
        itemCount: staffList.length,
        itemBuilder: (context, index) {
          final staff = staffList[index];
          return ListTile(
            leading: Icon(Icons.person),
            title: Text(staff['username']),
            subtitle: Text('Chức vụ: ${staff['role']}'),
          );
        },
      ),
    );
  }
}
