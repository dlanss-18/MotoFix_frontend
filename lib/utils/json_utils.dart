/// Helper konversi JSON yang toleran terhadap tipe data dari MySQL.
///
/// `mysql2` dapat mengembalikan angka sebagai string (mis. DECIMAL),
/// sehingga model Dart perlu melakukan konversi defensif.
library;

int? jsonInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

num? jsonNum(dynamic value) {
  if (value == null) return null;
  if (value is num) return value;
  return num.tryParse(value.toString());
}

String? jsonString(dynamic value) {
  if (value == null) return null;
  final text = value.toString();
  return text.isEmpty ? null : text;
}

String jsonStringOrEmpty(dynamic value) => jsonString(value) ?? '';

/// Boolean toleran untuk kolom TINYINT MySQL (1/0) maupun boolean JSON.
bool jsonBool(dynamic value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  final text = value.toString().trim().toLowerCase();
  if (['1', 'true', 'yes', 'ya'].contains(text)) return true;
  if (['0', 'false', 'no', 'tidak'].contains(text)) return false;
  return fallback;
}

DateTime? jsonDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString());
}

List<T> jsonList<T>(dynamic value, T Function(Map<String, dynamic>) fromJson) {
  if (value is! List) return <T>[];
  return value
      .whereType<Map<String, dynamic>>()
      .map(fromJson)
      .toList(growable: false);
}

Map<String, dynamic> asJsonMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return <String, dynamic>{};
}
