import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kontrak penyimpanan token agar dapat diganti saat pengujian.
abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

/// Penyimpanan token JWT MotoFix.
///
/// - Utama: `flutter_secure_storage` (Android Keystore / iOS Keychain /
///   WebCrypto pada HTTPS atau localhost).
/// - Cadangan: `shared_preferences` hanya dipakai bila secure storage tidak
///   tersedia (mis. Flutter web yang dibuka lewat HTTP biasa), agar pengguna
///   tidak kehilangan sesi karena keterbatasan platform.
class TokenStorage implements TokenStore {
  TokenStorage({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const String _tokenKey = 'motofix_token';

  /// Batas waktu operasi secure storage. Keystore yang bermasalah tidak boleh
  /// membuat aplikasi menggantung pada splash screen.
  static const Duration _timeout = Duration(seconds: 5);

  final FlutterSecureStorage _secureStorage;

  @override
  Future<String?> read() async {
    try {
      final value = await _secureStorage
          .read(key: _tokenKey)
          .timeout(_timeout);
      if (value != null && value.isNotEmpty) return value;
    } catch (error) {
      debugPrint('Secure storage tidak tersedia saat membaca token: $error');
      return _readFallback();
    }

    // Token lama (sebelum secure storage) dipindahkan otomatis.
    final legacy = await _readFallback();
    if (legacy != null) {
      try {
        await _secureStorage.write(key: _tokenKey, value: legacy);
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_tokenKey);
      } catch (_) {
        // Biarkan token di penyimpanan cadangan bila migrasi gagal.
      }
    }

    return legacy;
  }

  @override
  Future<void> write(String token) async {
    try {
      await _secureStorage
          .write(key: _tokenKey, value: token)
          .timeout(_timeout);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      return;
    } catch (error) {
      debugPrint('Secure storage tidak tersedia saat menyimpan token: $error');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  @override
  Future<void> delete() async {
    try {
      await _secureStorage.delete(key: _tokenKey).timeout(_timeout);
    } catch (error) {
      debugPrint('Secure storage tidak tersedia saat menghapus token: $error');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<String?> _readFallback() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_tokenKey);
      return token == null || token.isEmpty ? null : token;
    } catch (_) {
      return null;
    }
  }
}
