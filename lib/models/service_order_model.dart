import '../config/api_config.dart';
import '../utils/json_utils.dart';

/// Status yang diterima backend: `menunggu`, `dikerjakan`, `selesai`.
class ServiceStatus {
  ServiceStatus._();

  static const String waiting = 'menunggu';
  static const String inProgress = 'dikerjakan';
  static const String done = 'selesai';

  static const List<String> all = [waiting, inProgress, done];

  static String label(String status) {
    switch (status) {
      case waiting:
        return 'Menunggu';
      case inProgress:
        return 'Dikerjakan';
      case done:
        return 'Selesai';
      default:
        return status;
    }
  }
}

/// Pesanan servis kendaraan.
class ServiceOrderModel {
  const ServiceOrderModel({
    required this.id,
    required this.vehicleId,
    required this.complaint,
    required this.serviceDate,
    required this.status,
    required this.cost,
    this.plateNumber,
    this.brand,
    this.model,
    this.year,
    this.vehiclePhoto,
    this.customerId,
    this.customerName,
    this.customerPhone,
    this.mechanicId,
    this.mechanicName,
    this.photo,
    this.createdAt,
  });

  final int id;
  final int vehicleId;
  final String? plateNumber;
  final String? brand;
  final String? model;
  final int? year;
  final String? vehiclePhoto;
  final int? customerId;
  final String? customerName;
  final String? customerPhone;
  final int? mechanicId;
  final String? mechanicName;
  final String complaint;
  final DateTime serviceDate;
  final String status;
  final num cost;

  /// Path foto pekerjaan dari backend.
  final String? photo;
  final DateTime? createdAt;

  bool get isDone => status == ServiceStatus.done;
  bool get isInProgress => status == ServiceStatus.inProgress;
  bool get isWaiting => status == ServiceStatus.waiting;
  bool get hasMechanic => mechanicId != null;

  String get vehicleName {
    final name = [brand, model].whereType<String>().where((e) => e.isNotEmpty);
    return name.isEmpty ? (plateNumber ?? 'Kendaraan') : name.join(' ');
  }

  String? get photoUrl => ApiConfig.photoUrl(photo);
  String? get vehiclePhotoUrl => ApiConfig.photoUrl(vehiclePhoto);

  factory ServiceOrderModel.fromJson(Map<String, dynamic> json) {
    final rawDate = jsonString(json['service_date']);
    return ServiceOrderModel(
      id: jsonInt(json['id']) ?? 0,
      vehicleId: jsonInt(json['vehicle_id']) ?? 0,
      plateNumber: jsonString(json['plate_number']),
      brand: jsonString(json['brand']),
      model: jsonString(json['model']),
      year: jsonInt(json['year']),
      vehiclePhoto: jsonString(json['vehicle_photo']),
      customerId: jsonInt(json['customer_id']),
      customerName: jsonString(json['customer_name']),
      customerPhone: jsonString(json['customer_phone']),
      mechanicId: jsonInt(json['mechanic_id']),
      mechanicName: jsonString(json['mechanic_name']),
      complaint: jsonStringOrEmpty(json['complaint']),
      serviceDate: rawDate != null
          ? (DateTime.tryParse(rawDate) ?? DateTime.now())
          : DateTime.now(),
      status: jsonString(json['status']) ?? ServiceStatus.waiting,
      cost: jsonNum(json['cost']) ?? 0,
      photo: jsonString(json['photo']),
      createdAt: jsonDate(json['created_at']),
    );
  }
}
