import '../config/api_config.dart';
import '../utils/json_utils.dart';
import 'service_order_model.dart';

/// Kendaraan milik pelanggan.
class VehicleModel {
  const VehicleModel({
    required this.id,
    required this.customerId,
    required this.plateNumber,
    required this.brand,
    required this.model,
    this.customerName,
    this.customerPhone,
    this.year,
    this.photo,
    this.createdAt,
    this.serviceOrders = const [],
  });

  final int id;
  final int customerId;
  final String? customerName;
  final String? customerPhone;
  final String plateNumber;
  final String brand;
  final String model;
  final int? year;

  /// Path relatif dari backend, mis. `/uploads/foto.png`.
  final String? photo;
  final DateTime? createdAt;

  /// Terisi hanya pada respons detail kendaraan.
  final List<ServiceOrderModel> serviceOrders;

  String get displayName => '$brand $model';

  String get yearLabel => year == null ? '-' : year.toString();

  String? get photoUrl => ApiConfig.photoUrl(photo);

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: jsonInt(json['id']) ?? 0,
      customerId: jsonInt(json['customer_id']) ?? 0,
      customerName: jsonString(json['customer_name']),
      customerPhone: jsonString(json['customer_phone']),
      plateNumber: jsonStringOrEmpty(json['plate_number']),
      brand: jsonStringOrEmpty(json['brand']),
      model: jsonStringOrEmpty(json['model']),
      year: jsonInt(json['year']),
      photo: jsonString(json['photo']),
      createdAt: jsonDate(json['created_at']),
      serviceOrders: jsonList(
        json['service_orders'],
        ServiceOrderModel.fromJson,
      ),
    );
  }
}
