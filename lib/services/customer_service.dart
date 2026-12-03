import '../models/customer_model.dart';
import '../utils/json_utils.dart';
import 'api_service.dart';

/// Service CRUD pelanggan.
class CustomerService {
  CustomerService(this._api);

  final ApiService _api;

  /// GET /api/customers?q=
  Future<List<CustomerModel>> list({String? query}) async {
    final data = await _api.get(
      '/customers',
      query: {'q': query?.trim()},
    );
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(CustomerModel.fromJson)
        .toList(growable: false);
  }

  /// GET /api/customers/:id
  Future<CustomerModel> detail(int id) async {
    final data = await _api.get('/customers/$id');
    return CustomerModel.fromJson(asJsonMap(data));
  }

  /// GET /api/customers/me (role user)
  ///
  /// Profil pelanggan milik akun yang login, ditentukan backend dari token.
  Future<CustomerModel> me() async {
    final data = await _api.get('/customers/me');
    return CustomerModel.fromJson(asJsonMap(data));
  }

  /// PUT /api/customers/me (role user)
  Future<CustomerModel> updateMe({
    required String name,
    required String phone,
    String? address,
  }) async {
    final data = await _api.put('/customers/me', body: {
      'name': name.trim(),
      'phone': phone.trim(),
      'address': (address == null || address.trim().isEmpty)
          ? null
          : address.trim(),
    });
    return CustomerModel.fromJson(asJsonMap(data));
  }

  /// POST /api/customers (admin)
  Future<CustomerModel> create({
    required String name,
    required String phone,
    String? address,
  }) async {
    final data = await _api.post('/customers', body: {
      'name': name.trim(),
      'phone': phone.trim(),
      if (address != null && address.trim().isNotEmpty)
        'address': address.trim(),
    });
    return CustomerModel.fromJson(asJsonMap(data));
  }

  /// PUT /api/customers/:id (admin)
  Future<CustomerModel> update(
    int id, {
    required String name,
    required String phone,
    String? address,
  }) async {
    final data = await _api.put('/customers/$id', body: {
      'name': name.trim(),
      'phone': phone.trim(),
      'address': (address == null || address.trim().isEmpty)
          ? null
          : address.trim(),
    });
    return CustomerModel.fromJson(asJsonMap(data));
  }

  /// DELETE /api/customers/:id (admin)
  Future<void> delete(int id) async {
    await _api.delete('/customers/$id');
  }
}
