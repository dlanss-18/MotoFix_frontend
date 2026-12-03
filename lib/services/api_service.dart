import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';

/// Error dari backend atau koneksi, siap ditampilkan ke pengguna.
class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const [],
  });

  final String message;
  final int? statusCode;
  final List<String> fieldErrors;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isValidation => statusCode == 400;
  bool get isConflict => statusCode == 409;
  bool get isNetwork => statusCode == null;

  @override
  String toString() => message;
}

/// Klien REST API MotoFix yang dipakai seluruh service.
///
/// Menangani:
/// - header `Authorization: Bearer <token>`
/// - envelope `{ success, message, data }`
/// - parsing error (Zod, 401, 403, 404, 409, 500)
/// - upload `multipart/form-data` dengan field `photo`
/// - timeout dan kegagalan koneksi
class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? _token;

  /// Dipanggil ketika backend merespons 401 (token kedaluwarsa/tidak valid).
  void Function()? onUnauthorized;

  String? get token => _token;

  void setToken(String? token) {
    _token = token;
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (_token != null && _token!.isNotEmpty)
          'Authorization': 'Bearer $_token',
      };

  Uri _uri(String path, [Map<String, String?>? query]) {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    if (query == null) return uri;
    final filtered = <String, String>{};
    query.forEach((key, value) {
      if (value != null && value.isNotEmpty) filtered[key] = value;
    });
    if (filtered.isEmpty) return uri;
    return uri.replace(queryParameters: filtered);
  }

  Future<dynamic> get(
    String path, {
    Map<String, String?>? query,
    bool handleUnauthorized = true,
  }) =>
      _send(
        'GET',
        path,
        query: query,
        handleUnauthorized: handleUnauthorized,
      );

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    bool handleUnauthorized = true,
  }) =>
      _send('POST', path, body: body, handleUnauthorized: handleUnauthorized);

  Future<dynamic> put(String path, {Map<String, dynamic>? body}) =>
      _send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  /// Kirim `multipart/form-data`. File dikirim hanya jika [photoBytes] ada.
  Future<dynamic> multipart(
    String method,
    String path, {
    Map<String, String?> fields = const {},
    Uint8List? photoBytes,
    String? photoName,
    Duration? timeout,
  }) async {
    try {
      final request = http.MultipartRequest(method, _uri(path));
      request.headers.addAll(_headers);
      fields.forEach((key, value) {
        if (value != null) request.fields[key] = value;
      });
      if (photoBytes != null) {
        final name = photoName ?? 'photo.jpg';
        request.files.add(
          http.MultipartFile.fromBytes(
            'photo',
            photoBytes,
            filename: name,
            // Backend memvalidasi MIME, bukan hanya ekstensi.
            contentType: _photoContentType(name),
          ),
        );
      }

      final limit = timeout ?? ApiConfig.timeout;
      final streamed = await _client.send(request).timeout(limit);
      // Baca body juga dibatasi: server yang berhenti di tengah respons tidak
      // boleh membuat tombol loading berputar tanpa akhir.
      final response =
          await http.Response.fromStream(streamed).timeout(limit);
      return _handle(response, handleUnauthorized: true);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Koneksi ke server terlalu lama. Periksa jaringan dan coba lagi.',
      );
    } on http.ClientException {
      throw ApiException(_connectionMessage);
    } catch (_) {
      throw ApiException(_connectionMessage);
    }
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String?>? query,
    bool handleUnauthorized = true,
  }) async {
    try {
      final uri = _uri(path, query);
      final headers = {
        ..._headers,
        if (body != null) 'Content-Type': 'application/json; charset=utf-8',
      };

      late http.Response response;
      switch (method) {
        case 'GET':
          response = await _client
              .get(uri, headers: headers)
              .timeout(ApiConfig.timeout);
          break;
        case 'POST':
          response = await _client
              .post(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(ApiConfig.timeout);
          break;
        case 'PUT':
          response = await _client
              .put(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(ApiConfig.timeout);
          break;
        case 'PATCH':
          response = await _client
              .patch(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(ApiConfig.timeout);
          break;
        case 'DELETE':
          response = await _client
              .delete(uri, headers: headers)
              .timeout(ApiConfig.timeout);
          break;
        default:
          throw ApiException('Method HTTP tidak didukung');
      }

      return _handle(response, handleUnauthorized: handleUnauthorized);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Koneksi ke server terlalu lama. Periksa jaringan dan coba lagi.',
      );
    } on http.ClientException {
      throw ApiException(_connectionMessage);
    } catch (_) {
      throw ApiException(_connectionMessage);
    }
  }

  MediaType _photoContentType(String filename) {
    final dot = filename.lastIndexOf('.');
    final extension = dot == -1
        ? 'jpg'
        : filename.substring(dot + 1).toLowerCase();
    switch (extension) {
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      default:
        return MediaType('image', 'jpeg');
    }
  }

  dynamic _handle(
    http.Response response, {
    bool handleUnauthorized = true,
  }) {
    final status = response.statusCode;
    dynamic decoded;

    if (response.body.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        if (status >= 200 && status < 300) {
          throw ApiException('Respons server tidak dapat dibaca');
        }
      }
    }

    if (status >= 200 && status < 300) {
      if (decoded is Map<String, dynamic>) {
        if (decoded['success'] == false) {
          throw ApiException(
            decoded['message']?.toString() ?? 'Permintaan gagal diproses',
            statusCode: status,
          );
        }
        return decoded['data'];
      }
      return decoded;
    }

    final message = _errorMessage(status, decoded);
    final fieldErrors = _fieldErrors(decoded);

    if (status == 401 && handleUnauthorized) {
      onUnauthorized?.call();
    }

    throw ApiException(
      message,
      statusCode: status,
      fieldErrors: fieldErrors,
    );
  }

  String _errorMessage(int status, dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final message = decoded['message']?.toString();
      if (message != null && message.trim().isNotEmpty) return message;
    }

    switch (status) {
      case 400:
        return 'Data yang dikirim tidak valid';
      case 401:
        return 'Sesi Anda berakhir, silakan login kembali';
      case 403:
        return 'Anda tidak memiliki akses untuk tindakan ini';
      case 404:
        return 'Data tidak ditemukan';
      case 409:
        return 'Data sudah terdaftar';
      case 500:
        return 'Terjadi kesalahan pada server';
      default:
        return 'Permintaan gagal (HTTP $status)';
    }
  }

  List<String> _fieldErrors(dynamic decoded) {
    if (decoded is! Map<String, dynamic>) return const [];
    final errors = decoded['errors'];
    if (errors is! List) return const [];
    return errors
        .map((e) {
          if (e is Map && e['message'] != null) return e['message'].toString();
          return e.toString();
        })
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
  }

  String get _connectionMessage =>
      'Tidak dapat terhubung ke server (${ApiConfig.baseUrl}). '
      'Pastikan backend berjalan dan alamat API benar.';

  void dispose() => _client.close();
}
