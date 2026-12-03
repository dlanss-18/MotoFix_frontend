import 'package:intl/intl.dart';

/// Format tanggal, angka, dan sapaan yang dipakai seluruh UI.
class AppFormatters {
  AppFormatters._();

  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _decimal = NumberFormat.decimalPattern('id_ID');

  static final DateFormat _apiDate = DateFormat('yyyy-MM-dd');
  static final DateFormat _shortDate = DateFormat('d MMM yyyy', 'id_ID');
  static final DateFormat _longDate = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy', 'id_ID');

  /// `150000` → `Rp 150.000`.
  static String currency(num value) => _currency.format(value);

  static String number(num value) => _decimal.format(value);

  /// Format yang diterima backend: `YYYY-MM-DD`.
  static String apiDate(DateTime date) => _apiDate.format(date);

  /// `21 Nov 2026`.
  static String date(DateTime? date) =>
      date == null ? '-' : _shortDate.format(date);

  /// `Sabtu, 21 November 2026`.
  static String longDate(DateTime? date) =>
      date == null ? '-' : _longDate.format(date);

  static String monthYear(DateTime date) => _monthYear.format(date);

  /// Hari ini / kemarin / tanggal singkat.
  static String relativeDate(DateTime? date) {
    if (date == null) return '-';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return _shortDate.format(date);
  }

  /// Sapaan sesuai jam perangkat.
  static String greeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  /// `0812...` → `0812-...` tidak diubah; hanya memastikan tidak kosong.
  static String orDash(String? value) {
    if (value == null || value.trim().isEmpty) return '-';
    return value.trim();
  }
}
