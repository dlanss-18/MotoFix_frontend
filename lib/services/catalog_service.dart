import 'dart:typed_data';

import '../config/api_config.dart';
import '../models/product_model.dart';
import '../models/service_price_model.dart';
import '../utils/json_utils.dart';
import 'api_service.dart';

/// Service daftar harga servis dan katalog produk sparepart.
///
/// Semua data diambil dari backend MotoFix, bukan data statis di aplikasi.
class CatalogService {
  CatalogService(this._api);

  final ApiService _api;

  /// GET /api/services?q=
  Future<List<ServicePriceModel>> services({String? query}) async {
    final data = await _api.get(
      '/services',
      query: {'q': query?.trim()},
    );
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ServicePriceModel.fromJson)
        .toList(growable: false);
  }

  /// GET /api/services/:id
  Future<ServicePriceModel> serviceDetail(int id) async {
    final data = await _api.get('/services/$id');
    return ServicePriceModel.fromJson(asJsonMap(data));
  }

  /// GET /api/products/categories
  Future<List<ProductCategoryModel>> productCategories() async {
    final data = await _api.get('/products/categories');
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ProductCategoryModel.fromJson)
        .toList(growable: false);
  }

  /// GET /api/products?q=&category=
  Future<List<ProductModel>> products({
    String? query,
    String? categorySlug,
  }) async {
    final data = await _api.get(
      '/products',
      query: {
        'q': query?.trim(),
        'category': categorySlug,
      },
    );
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ProductModel.fromJson)
        .toList(growable: false);
  }

  /// GET /api/products/:id
  Future<ProductModel> productDetail(int id) async {
    final data = await _api.get('/products/$id');
    return ProductModel.fromJson(asJsonMap(data));
  }

  /// POST /api/products (admin). Foto dikirim ke backend lalu Cloudinary.
  Future<ProductModel> createProduct({
    required int categoryId,
    required String name,
    required String brand,
    String description = '',
    required num price,
    required int stock,
    bool isAvailable = true,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final data = await _api.multipart(
      'POST',
      '/products',
      fields: {
        'category_id': categoryId.toString(),
        'name': name.trim(),
        'brand': brand.trim(),
        'description': description.trim(),
        'price': price.toString(),
        'stock': stock.toString(),
        'is_available': isAvailable ? 'true' : 'false',
      },
      photoBytes: photoBytes,
      photoName: photoName,
      timeout: ApiConfig.uploadTimeout,
    );
    return ProductModel.fromJson(asJsonMap(data));
  }

  /// PUT /api/products/:id (admin).
  ///
  /// [removeImage] menghapus foto lama dari Cloudinary tanpa mengunggah foto
  /// baru. Jika [photoBytes] ada, backend mengganti foto lama setelah data
  /// produk berhasil disimpan.
  Future<ProductModel> updateProduct(
    int id, {
    required int categoryId,
    required String name,
    required String brand,
    String description = '',
    required num price,
    required int stock,
    bool isAvailable = true,
    bool removeImage = false,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final data = await _api.multipart(
      'PUT',
      '/products/$id',
      fields: {
        'category_id': categoryId.toString(),
        'name': name.trim(),
        'brand': brand.trim(),
        'description': description.trim(),
        'price': price.toString(),
        'stock': stock.toString(),
        'is_available': isAvailable ? 'true' : 'false',
        if (removeImage) 'remove_image': 'true',
      },
      photoBytes: photoBytes,
      photoName: photoName,
      timeout: ApiConfig.uploadTimeout,
    );
    return ProductModel.fromJson(asJsonMap(data));
  }

  /// DELETE /api/products/:id (admin). Backend juga menghapus foto Cloudinary.
  Future<void> deleteProduct(int id) async {
    await _api.delete('/products/$id');
  }
}
