import 'dart:typed_data';

import '../models/vehicle_model.dart';
import '../utils/json_utils.dart';
import 'api_service.dart';

/// Service CRUD kendaraan, termasuk upload foto (field `photo`).
class VehicleService {
  VehicleService(this._api);

  final ApiService _api;

  /// GET /api/vehicles?q=&customer_id=
  Future<List<VehicleModel>> list({
    String? query,
    int? customerId,
  }) async {
    final data = await _api.get(
      '/vehicles',
      query: {
        'q': query?.trim(),
        'customer_id': customerId?.toString(),
      },
    );
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(VehicleModel.fromJson)
        .toList(growable: false);
  }

  /// GET /api/vehicles/:id
  Future<VehicleModel> detail(int id) async {
    final data = await _api.get('/vehicles/$id');
    return VehicleModel.fromJson(asJsonMap(data));
  }

  /// POST /api/vehicles (admin atau role user, multipart/form-data).
  ///
  /// Untuk role `user`, [customerId] boleh null: backend memakai pelanggan
  /// milik akun yang login.
  Future<VehicleModel> create({
    int? customerId,
    required String plateNumber,
    required String brand,
    required String model,
    required int year,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final data = await _api.multipart(
      'POST',
      '/vehicles',
      fields: {
        if (customerId != null) 'customer_id': customerId.toString(),
        'plate_number': plateNumber.trim().toUpperCase(),
        'brand': brand.trim(),
        'model': model.trim(),
        'year': year.toString(),
      },
      photoBytes: photoBytes,
      photoName: photoName,
    );
    return VehicleModel.fromJson(asJsonMap(data));
  }

  /// PUT /api/vehicles/:id (admin atau role user, multipart/form-data).
  Future<VehicleModel> update(
    int id, {
    int? customerId,
    required String plateNumber,
    required String brand,
    required String model,
    required int year,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final data = await _api.multipart(
      'PUT',
      '/vehicles/$id',
      fields: {
        if (customerId != null) 'customer_id': customerId.toString(),
        'plate_number': plateNumber.trim().toUpperCase(),
        'brand': brand.trim(),
        'model': model.trim(),
        'year': year.toString(),
      },
      photoBytes: photoBytes,
      photoName: photoName,
    );
    return VehicleModel.fromJson(asJsonMap(data));
  }

  /// DELETE /api/vehicles/:id (admin)
  Future<void> delete(int id) async {
    await _api.delete('/vehicles/$id');
  }
}
