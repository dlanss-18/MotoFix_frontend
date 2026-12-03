import 'dart:typed_data';

import '../models/service_order_model.dart';
import '../utils/formatters.dart';
import '../utils/json_utils.dart';
import 'api_service.dart';

/// Service pesanan servis.
class ServiceOrderService {
  ServiceOrderService(this._api);

  final ApiService _api;

  /// GET /api/service-orders?status=&mechanic_id=&vehicle_id=
  ///
  /// Mekanik otomatis hanya menerima pesanan miliknya dari backend.
  Future<List<ServiceOrderModel>> list({
    String? status,
    int? mechanicId,
    int? vehicleId,
  }) async {
    final data = await _api.get(
      '/service-orders',
      query: {
        'status': status,
        'mechanic_id': mechanicId?.toString(),
        'vehicle_id': vehicleId?.toString(),
      },
    );
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ServiceOrderModel.fromJson)
        .toList(growable: false);
  }

  /// GET /api/service-orders/:id
  Future<ServiceOrderModel> detail(int id) async {
    final data = await _api.get('/service-orders/$id');
    return ServiceOrderModel.fromJson(asJsonMap(data));
  }

  /// POST /api/service-orders (admin, multipart jika ada foto).
  Future<ServiceOrderModel> create({
    required int vehicleId,
    required int mechanicId,
    required String complaint,
    required DateTime serviceDate,
    String? status,
    num? cost,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final data = await _api.multipart(
      'POST',
      '/service-orders',
      fields: {
        'vehicle_id': vehicleId.toString(),
        'mechanic_id': mechanicId.toString(),
        'complaint': complaint.trim(),
        'service_date': AppFormatters.apiDate(serviceDate),
        'status': status ?? ServiceStatus.waiting,
        'cost': (cost ?? 0).toString(),
      },
      photoBytes: photoBytes,
      photoName: photoName,
    );
    return ServiceOrderModel.fromJson(asJsonMap(data));
  }

  /// POST /api/service-orders/bookings (role user, multipart jika ada foto).
  ///
  /// `mechanicId` opsional: pelanggan boleh memilih mekanik terdaftar. Jika
  /// null, backend menyimpan `mechanic_id` NULL dan bengkel yang menugaskan.
  Future<ServiceOrderModel> createBooking({
    required int vehicleId,
    required String complaint,
    required DateTime serviceDate,
    int? mechanicId,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final data = await _api.multipart(
      'POST',
      '/service-orders/bookings',
      fields: {
        'vehicle_id': vehicleId.toString(),
        if (mechanicId != null) 'mechanic_id': mechanicId.toString(),
        'complaint': complaint.trim(),
        'service_date': AppFormatters.apiDate(serviceDate),
      },
      photoBytes: photoBytes,
      photoName: photoName,
    );
    return ServiceOrderModel.fromJson(asJsonMap(data));
  }

  /// PUT /api/service-orders/:id (admin).
  Future<ServiceOrderModel> update(
    int id, {
    required int vehicleId,
    required int mechanicId,
    required String complaint,
    required DateTime serviceDate,
    required String status,
    required num cost,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final data = await _api.multipart(
      'PUT',
      '/service-orders/$id',
      fields: {
        'vehicle_id': vehicleId.toString(),
        'mechanic_id': mechanicId.toString(),
        'complaint': complaint.trim(),
        'service_date': AppFormatters.apiDate(serviceDate),
        'status': status,
        'cost': cost.toString(),
      },
      photoBytes: photoBytes,
      photoName: photoName,
    );
    return ServiceOrderModel.fromJson(asJsonMap(data));
  }

  /// PATCH /api/service-orders/:id/status
  ///
  /// Mekanik hanya boleh mengirim `status` (+ foto). `cost` hanya untuk admin.
  Future<ServiceOrderModel> updateStatus(
    int id, {
    required String status,
    num? cost,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final data = await _api.multipart(
      'PATCH',
      '/service-orders/$id/status',
      fields: {
        'status': status,
        if (cost != null) 'cost': cost.toString(),
      },
      photoBytes: photoBytes,
      photoName: photoName,
    );
    return ServiceOrderModel.fromJson(asJsonMap(data));
  }

  /// DELETE /api/service-orders/:id (admin)
  Future<void> delete(int id) async {
    await _api.delete('/service-orders/$id');
  }
}
