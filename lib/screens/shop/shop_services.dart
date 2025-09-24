import 'package:kioskhome/models/shop.dart';
import 'package:kioskhome/repository/shop_repository.dart';

class ShopService {
  final ShopRepository repository;

  ShopService({required this.repository});

  Future<Shop> createShop(String name, String? address) async {
    if (name.trim().isEmpty) {
      throw Exception("Tên cửa hàng không được để trống");
    }

    // Thêm business logic nếu cần
    final shop = await repository.createShop(name.trim(), address?.trim());
    return shop;
  }

  Future<List<Shop>> getShops() async {
    return repository.getShops();
  }

  Future<void> deleteShop(String id) async {
    await repository.deleteShop(id);
  }

  Future<Shop> updateShop(String id, String name, String? address) async {
    if (name.trim().isEmpty) {
      throw Exception("Tên cửa hàng không được để trống");
    }

    final updatedShop = await repository.updateShop(
      id,
      name.trim(),
      address!.trim(),
    );
    return updatedShop;
  }
}
