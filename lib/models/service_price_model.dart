import '../utils/json_utils.dart';

/// Layanan bengkel pada halaman "Daftar Harga Servis".
class ServicePriceModel {
  const ServicePriceModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.icon = 'service',
    this.isActive = true,
  });

  final int id;
  final String name;
  final String description;
  final num price;

  /// Kunci ikon dari backend, mis. `cvt`, `oil`, `brake`.
  final String icon;
  final bool isActive;

  factory ServicePriceModel.fromJson(Map<String, dynamic> json) {
    return ServicePriceModel(
      id: jsonInt(json['id']) ?? 0,
      name: jsonStringOrEmpty(json['name']),
      description: jsonStringOrEmpty(json['description']),
      price: jsonNum(json['price']) ?? 0,
      icon: jsonString(json['icon']) ?? 'service',
      isActive: jsonBool(json['is_active'], fallback: true),
    );
  }
}
