import '../utils/json_utils.dart';
import 'vehicle_model.dart';

/// Pelanggan bengkel.
class CustomerModel {
  const CustomerModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.createdAt,
    this.vehicleCount = 0,
    this.vehicles = const [],
  });

  final int id;
  final String name;
  final String phone;

  /// Email akun login (hanya tersedia jika pelanggan punya akun role `user`).
  final String? email;
  final String? address;
  final DateTime? createdAt;
  final int vehicleCount;

  /// Terisi hanya pada respons detail pelanggan.
  final List<VehicleModel> vehicles;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: jsonInt(json['id']) ?? 0,
      name: jsonStringOrEmpty(json['name']),
      phone: jsonStringOrEmpty(json['phone']),
      email: jsonString(json['email']),
      address: jsonString(json['address']),
      createdAt: jsonDate(json['created_at']),
      vehicleCount: jsonInt(json['vehicle_count']) ?? 0,
      vehicles: jsonList(json['vehicles'], VehicleModel.fromJson),
    );
  }
}
