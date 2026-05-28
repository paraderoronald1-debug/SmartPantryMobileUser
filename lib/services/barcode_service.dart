import 'package:dio/dio.dart';

class BarcodeProduct {
  const BarcodeProduct({
    required this.barcode,
    required this.name,
    required this.category,
    required this.imageUrl,
  });

  final String barcode;
  final String name;
  final String category;
  final String imageUrl;
}

class BarcodeService {
  BarcodeService([Dio? dio])
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: 'https://world.openfoodfacts.org',
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 20),
            ));

  final Dio _dio;

  Future<BarcodeProduct?> fetchProduct(String barcode) async {
    if (barcode.trim().isEmpty) {
      return null;
    }

    try {
      final response = await _dio.get('/api/v0/product/$barcode.json');
      if (response.statusCode != 200) {
        return null;
      }

      final data = response.data as Map<String, dynamic>?;
      final status = data?['status'];
      if (status != 1) {
        return null;
      }

      final productData = data?['product'] as Map<String, dynamic>?;
      if (productData == null) {
        return null;
      }

      final productName = productData['product_name']?.toString().trim() ?? '';
      final category = productData['categories']?.toString().trim() ?? '';
      final imageUrl = productData['image_url']?.toString().trim() ??
          productData['image_front_url']?.toString().trim() ??
          '';

      return BarcodeProduct(
        barcode: barcode,
        name: productName,
        category: category,
        imageUrl: imageUrl,
      );
    } catch (_) {
      return null;
    }
  }
}
