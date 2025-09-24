import 'package:kioskhome/models/customer.dart';
import 'package:kioskhome/models/receipt.dart';
import 'package:kioskhome/repository/receipt_repository.dart';
import 'package:kioskhome/repository/customer_repository.dart';

class ReceiptService {
  final ReceiptRepository _receiptRepo;
  final CustomerRepository _customerRepo;

  ReceiptService({
    required ReceiptRepository receiptRepo,
    required CustomerRepository customerRepo,
  }) : _receiptRepo = receiptRepo,
       _customerRepo = customerRepo;

  Future<List<Receipt>> getAllReceipts() async {
    return await _receiptRepo.getAllReceiptsWithItems();
  }

  Future<void> createReceipt(Receipt receipt) async {
    await _receiptRepo.createReceipt(receipt);
  }

  Future<void> deleteReceipt(String id) async {
    await _receiptRepo.deleteReceipt(id as int);
  }

  Future<Customer> getOrCreateCustomer(String name, String phone) async {
    return await _customerRepo.getOrCreateCustomer(name, phone);
  }
}
