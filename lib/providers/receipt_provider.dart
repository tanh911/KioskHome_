// lib/providers/receipt_provider.dart
import 'package:kioskhome/models/customer.dart';
import 'package:kioskhome/screens/receipt/receipt_service.dart';
import 'package:flutter/material.dart';
import 'package:kioskhome/models/receipt.dart';

class ReceiptProvider with ChangeNotifier {
  final ReceiptService _receiptService;
  List<Receipt> _receipts = [];
  bool _isLoading = false;
  String _searchQuery = '';
  String? _error;
  String get searchQuery => _searchQuery;
  ReceiptProvider(this._receiptService);

  // --- State getters ---
  List<Receipt> get receipts => _receipts;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // --- Business logic ---
  Future<void> loadReceipts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _receipts = await _receiptService.getAllReceipts();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> addReceipt(Receipt receipt) async {
    try {
      await _receiptService.createReceipt(receipt);
      await loadReceipts(); // Reload data
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteReceipt(String id) async {
    try {
      await _receiptService.deleteReceipt(id);
      _receipts.removeWhere((r) => r.id == id);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<Customer> getCustomer(String name, String phone) async {
    return await _receiptService.getOrCreateCustomer(name, phone);
  }
}
