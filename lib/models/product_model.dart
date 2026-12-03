import '../config/api_config.dart';
import '../utils/json_utils.dart';

/// Kategori katalog sparepart, mis. "Oli Mesin".
class ProductCategoryModel {
  const ProductCategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.productCount = 0,
  });

  final int id;
  final String name;
  final String slug;
  final int productCount;

  factory ProductCategoryModel.fromJson(Map<String, dynamic> json) {
    return ProductCategoryModel(
      id: jsonInt(json['id']) ?? 0,
      name: jsonStringOrEmpty(json['name']),
      slug: jsonStringOrEmpty(json['slug']),
      productCount: jsonInt(json['product_count']) ?? 0,
    );
  }
}

/// Produk sparepart pada halaman katalog.
class ProductModel {
  const ProductModel({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.brand,
    required this.price,
    this.category = '',
    this.categorySlug = '',
    this.description = '',
    this.stock = 0,
    this.isAvailable = false,
    this.imageUrl,
    this.imagePublicId,
  });

  final int id;
  final int categoryId;
  final String category;
  final String categorySlug;
  final String name;
  final String brand;
  final String description;
  final num price;
  final int stock;

  /// Ketersediaan final dari backend (status aktif dan stok > 0).
  final bool isAvailable;

  /// URL gambar produk dari Cloudinary (atau path seed lama).
  final String? imageUrl;

  /// public_id Cloudinary; null untuk gambar seed lama.
  final String? imagePublicId;

  String? get photoUrl => ApiConfig.photoUrl(imageUrl);

  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  bool get isOutOfStock => !isAvailable;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: jsonInt(json['id']) ?? 0,
      categoryId: jsonInt(json['category_id']) ?? 0,
      category: jsonStringOrEmpty(json['category']),
      categorySlug: jsonStringOrEmpty(json['category_slug']),
      name: jsonStringOrEmpty(json['name']),
      brand: jsonStringOrEmpty(json['brand']),
      description: jsonStringOrEmpty(json['description']),
      price: jsonNum(json['price']) ?? 0,
      stock: jsonInt(json['stock']) ?? 0,
      isAvailable: jsonBool(json['is_available']),
      imageUrl: jsonString(json['image_url']) ?? jsonString(json['photo']),
      imagePublicId: jsonString(json['image_public_id']),
    );
  }
}
