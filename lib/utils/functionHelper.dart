import 'package:intl/intl.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:diacritic/diacritic.dart';

class FunctionHelper {
  String formatCurrency(int amount, {bool withSymbol = true}) {
    final formatter = NumberFormat.currency(
      locale: 'vi_VN',
      symbol: withSymbol ? ' đ' : '',
      decimalDigits: 0,
    );

    return formatter.format(amount).trim();
  }

  String formatCurrencyVND(int amount) {
    return formatCurrency(amount, withSymbol: true);
  }

  String hashPassword(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }

  String generateStoreId(String userEmail, String shopName) {
    final cleanName = shopName.trim().replaceAll(RegExp(r'\s+'), '_');
    final emailPrefix = userEmail.split('@').first;
    return '${emailPrefix}_$cleanName'.toLowerCase();
  }
}
