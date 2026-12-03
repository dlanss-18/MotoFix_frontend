import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/token_storage.dart';
import '../utils/session_events.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// State autentikasi global: token JWT, user, dan status sesi.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required ApiService apiService,
    required AuthService authService,
    TokenStore? tokenStorage,
  })  : _api = apiService,
        _auth = authService,
        _tokenStorage = tokenStorage ?? TokenStorage();

  // Token disimpan terenkripsi (lihat TokenStorage); cache user hanya berisi
  // nama/email/role sehingga aman di shared_preferences.
  static const String _userKey = 'motofix_user';

  final ApiService _api;
  final AuthService _auth;
  final TokenStore _tokenStorage;

  AuthStatus _status = AuthStatus.unknown;
  UserModel? _user;
  bool _isSubmitting = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  bool get isSubmitting => _isSubmitting;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isMechanic => _user?.isMechanic ?? false;
  bool get isCustomer => _user?.isCustomer ?? false;
  String? get errorMessage => _errorMessage;

  /// Dipanggil sekali saat aplikasi dibuka.
  Future<void> init() async {
    final minimumSplash = Future<void>.delayed(
      const Duration(milliseconds: 1500),
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = await _tokenStorage.read();

      if (token == null || token.isEmpty) {
        _status = AuthStatus.unauthenticated;
      } else {
        _api.setToken(token);

        // Tampilkan data cache lebih dulu agar UI tidak kosong saat offline.
        final cachedUser = prefs.getString(_userKey);
        if (cachedUser != null) {
          try {
            _user = UserModel.fromJson(
              jsonDecode(cachedUser) as Map<String, dynamic>,
            );
          } catch (_) {
            _user = null;
          }
        }

        try {
          // Pengecekan token saat startup tidak memunculkan dialog sesi.
          final freshUser = await _auth.profile(handleUnauthorized: false);
          _user = freshUser;
          await _persistUser(freshUser);
          _status = AuthStatus.authenticated;
        } on ApiException catch (error) {
          if (error.isUnauthorized) {
            await _clearSession(notify: false);
            _status = AuthStatus.unauthenticated;
          } else if (_user != null) {
            // Server tidak terjangkau, gunakan sesi cache.
            _status = AuthStatus.authenticated;
          } else {
            _status = AuthStatus.unauthenticated;
            _errorMessage = error.message;
          }
        }
      }
    } catch (_) {
      _status = AuthStatus.unauthenticated;
    }

    await minimumSplash;
    notifyListeners();
  }

  /// Login. Mengembalikan pesan error, atau `null` jika berhasil.
  Future<String?> login({
    required String email,
    required String password,
    required String role,
  }) async {
    _setSubmitting(true);

    try {
      final result =
          await _auth.login(email: email, password: password, role: role);
      await _startSession(result);
      return null;
    } on ApiException catch (error) {
      _errorMessage = _friendly(error);
      return _errorMessage;
    } catch (_) {
      _errorMessage = 'Login gagal. Silakan coba lagi.';
      return _errorMessage;
    } finally {
      _setSubmitting(false);
    }
  }

  /// Registrasi: role `user` (pelanggan) mendapat profil customer otomatis;
  /// `admin`/`mekanik` memerlukan [inviteCode] yang valid di server.
  Future<String?> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? inviteCode,
  }) async {
    _setSubmitting(true);

    try {
      final result = await _auth.register(
        name: name,
        email: email,
        password: password,
        role: role,
        inviteCode: inviteCode,
      );
      await _startSession(result);
      return null;
    } on ApiException catch (error) {
      _errorMessage = _friendly(error);
      return _errorMessage;
    } catch (_) {
      _errorMessage = 'Registrasi gagal. Silakan coba lagi.';
      return _errorMessage;
    } finally {
      _setSubmitting(false);
    }
  }

  Future<void> refreshProfile() async {
    try {
      final freshUser = await _auth.profile();
      _user = freshUser;
      await _persistUser(freshUser);
      notifyListeners();
    } on ApiException {
      // Diamkan: data lama tetap ditampilkan.
    }
  }

  Future<void> logout() async {
    await _clearSession();
    _status = AuthStatus.unauthenticated;
    _errorMessage = null;
    SessionEvents.resetToRoot();
    notifyListeners();
  }

  /// Dipanggil ApiService saat menerima HTTP 401.
  void handleSessionExpired() {
    if (_status == AuthStatus.unauthenticated) return;

    _clearSession();
    _status = AuthStatus.unauthenticated;
    _user = null;
    SessionEvents.resetToRoot();
    SessionEvents.showMessage(
      'Sesi Anda telah berakhir. Silakan login kembali.',
      isError: true,
    );
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> _startSession(AuthResult result) async {
    _api.setToken(result.token);
    _user = result.user;
    _status = AuthStatus.authenticated;
    _errorMessage = null;

    await _tokenStorage.write(result.token);
    await _persistUser(result.user);
    notifyListeners();
  }

  Future<void> _persistUser(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userKey, jsonEncode(user.toJson()));
    } catch (_) {
      // Gagal menyimpan cache bukan alasan menggagalkan login.
    }
  }

  Future<void> _clearSession({bool notify = true}) async {
    _api.setToken(null);

    try {
      await _tokenStorage.delete();

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userKey);
    } catch (_) {
      // Abaikan kegagalan menghapus storage.
    }

    _user = null;
    if (notify) notifyListeners();
  }

  void _setSubmitting(bool value) {
    _isSubmitting = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }

  String _friendly(ApiException error) {
    if (error.isNetwork) {
      return error.message;
    }
    if (error.fieldErrors.isNotEmpty) {
      return error.fieldErrors.first;
    }
    return error.message;
  }
}
