import '../models/user_model.dart';
import '../utils/json_utils.dart';
import 'api_service.dart';

class AuthResult {
  const AuthResult({required this.user, required this.token});

  final UserModel user;
  final String token;

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    return AuthResult(
      user: UserModel.fromJson(asJsonMap(json['user'])),
      token: jsonStringOrEmpty(json['token']),
    );
  }
}

/// Service autentikasi: register, login, profil, dan daftar mekanik.
class AuthService {
  AuthService(this._api);

  final ApiService _api;

  /// POST /api/auth/login
  ///
  /// 401 di sini berarti kredensial salah, bukan sesi kedaluwarsa,
  /// sehingga callback unauthorized tidak dipanggil.
  Future<AuthResult> login({
    required String email,
    required String password,
    required String role,
  }) async {
    final data = await _api.post(
      '/auth/login',
      body: {'email': email.trim(), 'password': password, 'role': role},
      handleUnauthorized: false,
    );
    return AuthResult.fromJson(asJsonMap(data));
  }

  /// POST /api/auth/register
  ///
  /// Role `user` (pelanggan) langsung membuat profil customer otomatis.
  /// Role `admin`/`mekanik` hanya diterima bila `inviteCode` cocok dengan
  /// `STAFF_INVITE_CODE` di server.
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? inviteCode,
  }) async {
    final data = await _api.post(
      '/auth/register',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'role': role,
        if (role != 'user' && inviteCode != null && inviteCode.isNotEmpty)
          'invite_code': inviteCode,
      },
      handleUnauthorized: false,
    );
    return AuthResult.fromJson(asJsonMap(data));
  }

  /// GET /api/auth/profile
  Future<UserModel> profile({bool handleUnauthorized = true}) async {
    final data = await _api.get(
      '/auth/profile',
      handleUnauthorized: handleUnauthorized,
    );
    return UserModel.fromJson(asJsonMap(asJsonMap(data)['user']));
  }

  /// GET /api/auth/mechanics (admin)
  Future<List<MechanicModel>> mechanics() async {
    final data = await _api.get('/auth/mechanics');
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(MechanicModel.fromJson)
        .toList(growable: false);
  }
}
