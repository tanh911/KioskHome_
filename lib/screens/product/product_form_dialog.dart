import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:kioskhome/screens/product/barcode_scanner_screen.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kioskhome/models/product.dart';
import 'package:mongo_dart/mongo_dart.dart' as mongo;

final String? apiUrl = dotenv.env['API_URL'];

class ProductFormDialog extends StatefulWidget {
  final Product? product;
  final Function(Product) onSubmit;

  const ProductFormDialog({super.key, this.product, required this.onSubmit});

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _stockController;
  late final TextEditingController _priceController;

  final ImagePicker _picker = ImagePicker();

  List<File> _selectedImages = [];
  Future<List<String>> _uploadAllImages() async {
    List<String> urls = [];

    for (var file in _selectedImages) {
      var uri = Uri.parse('$apiUrl/upload');
      var request = http.MultipartRequest("POST", uri);
      request.files.add(await http.MultipartFile.fromPath("file", file.path));

      var response = await request.send();

      if (response.statusCode == 200) {
        final res = await http.Response.fromStream(response);
        final data = jsonDecode(res.body);
        urls.add(data['url']); // lấy URL Cloudinary
      } else {
        debugPrint("Upload thất bại: ${response.statusCode}");
      }
    }

    return urls;
  }

  //pick image from camera or gallery
  Future<void> _pickImages() async {
    final pickedFiles = await _picker.pickMultiImage(
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (pickedFiles.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(pickedFiles.map((xfile) => File(xfile.path)));
      });
    }
  }

  Future<void> _pickFromCamera() async {
    final pickedFile = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (pickedFile != null) {
      setState(() {
        _selectedImages.add(File(pickedFile.path));
      });
    }
  }

  Future<void> _scanBarcode() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );

    if (result != null && mounted) {
      setState(() {
        _barcodeController.text = result; // gán barcode vào textfield
      });
    }
  }

  void _showPickOptions() {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text("Chụp ảnh"),
                onTap: () {
                  Navigator.pop(context);
                  _pickFromCamera();
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo),
                title: const Text("Chọn từ thư viện"),
                onTap: () {
                  Navigator.pop(context);
                  _pickImages();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.product?.productName ?? '',
    );
    _barcodeController = TextEditingController(
      text: widget.product?.productBarcode ?? '',
    );
    _stockController = TextEditingController(
      text: widget.product?.productStock.toString() ?? '0',
    );
    _priceController = TextEditingController(
      text: widget.product?.productPrice.toString() ?? '0',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.product == null ? 'Thêm sản phẩm' : 'Chỉnh sửa sản phẩm',
      ),
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: 'Tên sản phẩm'),
            ),
            TextField(
              controller: _barcodeController,
              decoration: InputDecoration(
                labelText: 'Mã vạch',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.qr_code_scanner),
                  onPressed: _scanBarcode,
                ),
              ),
            ),
            TextField(
              controller: _stockController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Số lượng'),
            ),
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Giá'),
            ),
            _selectedImages.isNotEmpty
                ? Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      _selectedImages.map((file) {
                        return Stack(
                          children: [
                            Image.file(
                              file,
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              right: 0,
                              top: 0,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedImages.remove(file);
                                  });
                                },
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                )
                : const Icon(Icons.image, size: 120, color: Colors.grey),

            ElevatedButton.icon(
              icon: const Icon(Icons.add_a_photo),
              label: const Text("Chọn ảnh"),
              onPressed: _showPickOptions,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        ElevatedButton(onPressed: _submitForm, child: const Text('Lưu')),
      ],
    );
  }

  Future<void> _submitForm() async {
    // Upload ảnh lên Cloudinary
    List<String> imageUrls = [];
    if (_selectedImages.isNotEmpty) {
      imageUrls = await _uploadAllImages();
    } else {
      imageUrls = widget.product?.productImage ?? [];
    }

    final product = Product(
      id: widget.product?.id ?? mongo.ObjectId().toHexString(),
      productName: _nameController.text,
      productBarcode: _barcodeController.text,
      productStock: int.tryParse(_stockController.text) ?? 0,
      productPrice: double.tryParse(_priceController.text) ?? 0.0,
      productImage: imageUrls, // 👉 giờ đã là link Cloudinary
      storeId: widget.product?.storeId ?? '',
      createdAt: widget.product?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    widget.onSubmit(product);
    Navigator.pop(context);
  }
}
