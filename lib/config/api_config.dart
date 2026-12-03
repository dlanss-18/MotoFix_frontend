/// Konfigurasi terpusat untuk koneksi ke backend MotoFix.
///
/// Default mengarah ke backend yang di-deploy di Vercel, sehingga aplikasi
/// tidak bergantung pada localhost. Untuk development lokal, override:
///
/// ```bash
/// flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
/// ```
class ApiConfig {
  ApiConfig._();

  static const String _override = String.fromEnvironment('API_BASE_URL');

  /// Base URL REST API, selalu tanpa garis miring di akhir.
  static String get baseUrl {
    final raw = _override.isNotEmpty ? _override : _defaultBaseUrl;
    return raw.endsWith('/')
        ? raw.substring(0, raw.length - 1)
        : raw;
  }

  static const String _defaultBaseUrl =
      'https://motofix-backend-pi.vercel.app/api';

  /// Origin server (tanpa `/api`), dipakai untuk menyusun URL foto.
  static String get origin {
    const suffix = '/api';
    final base = baseUrl;
    if (base.endsWith(suffix)) {
      return base.substring(0, base.length - suffix.length);
    }
    return base;
  }

  /// Mengubah path foto relatif dari backend (`/uploads/xxx.png`)
  /// menjadi URL lengkap yang bisa dimuat Flutter.
  static String? photoUrl(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    final clean = path.trim();
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    return '$origin${clean.startsWith('/') ? '' : '/'}$clean';
  }

  static const Duration timeout = Duration(seconds: 20);

  /// Upload foto produk ke Cloudinary bisa lebih lama dari request biasa.
  static const Duration uploadTimeout = Duration(seconds: 60);
  static const int maxPhotoSizeBytes = 2 * 1024 * 1024;
  static const List<String> allowedPhotoExtensions = ['jpg', 'jpeg', 'png'];

  /// Foto produk diunggah ke Cloudinary oleh backend.
  static const int maxProductPhotoSizeBytes = 5 * 1024 * 1024;
  static const List<String> allowedProductPhotoExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];
}
