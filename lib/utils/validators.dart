/// Validasi form yang mengikuti aturan validator backend (Zod).
///
/// Backend tetap menjadi penentu akhir; validasi ini hanya memberi
/// umpan balik cepat sebelum request dikirim.
class AppValidators {
  AppValidators._();

  static String? required(String? value, {String label = 'Field ini'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  static String? name(String? value, {String label = 'Nama'}) {
    final empty = required(value, label: label);
    if (empty != null) return empty;
    final length = value!.trim().length;
    if (length < 2) return '$label minimal 2 karakter';
    if (length > 100) return '$label maksimal 100 karakter';
    return null;
  }

  static String? email(String? value) {
    final empty = required(value, label: 'Email');
    if (empty != null) return empty;
    final email = value!.trim();
    if (email.length > 100) return 'Email maksimal 100 karakter';
    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(email)) return 'Format email tidak valid';
    return null;
  }

  static String? password(String? value) {
    final empty = required(value, label: 'Password');
    if (empty != null) return empty;
    if (value!.length < 6) return 'Password minimal 6 karakter';
    if (value.length > 72) return 'Password maksimal 72 karakter';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final empty = required(value, label: 'Konfirmasi password');
    if (empty != null) return empty;
    if (value != original) return 'Konfirmasi password tidak sama';
    return null;
  }

  static String? phone(String? value) {
    final empty = required(value, label: 'Nomor telepon');
    if (empty != null) return empty;
    final phone = value!.trim();
    if (phone.length < 6) return 'Nomor telepon minimal 6 karakter';
    if (phone.length > 20) return 'Nomor telepon maksimal 20 karakter';
    final pattern = RegExp(r'^[0-9+\-\s()]+$');
    if (!pattern.hasMatch(phone)) {
      return 'Nomor telepon hanya boleh berisi angka, +, -, spasi, atau kurung';
    }
    return null;
  }

  static String? address(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (value.trim().length > 255) return 'Alamat maksimal 255 karakter';
    return null;
  }

  static String? plateNumber(String? value) {
    final empty = required(value, label: 'Nomor polisi');
    if (empty != null) return empty;
    final plate = value!.trim().toUpperCase();
    if (plate.length < 3) return 'Nomor polisi minimal 3 karakter';
    if (plate.length > 15) return 'Nomor polisi maksimal 15 karakter';
    final pattern = RegExp(r'^[A-Z0-9\s-]+$');
    if (!pattern.hasMatch(plate)) {
      return 'Nomor polisi hanya boleh berisi huruf, angka, spasi, atau tanda hubung';
    }
    return null;
  }

  static String? vehicleBrand(String? value) {
    final empty = required(value, label: 'Merek kendaraan');
    if (empty != null) return empty;
    if (value!.trim().length > 50) return 'Merek maksimal 50 karakter';
    return null;
  }

  static String? vehicleModel(String? value) {
    final empty = required(value, label: 'Model kendaraan');
    if (empty != null) return empty;
    if (value!.trim().length > 50) return 'Model maksimal 50 karakter';
    return null;
  }

  static String? year(String? value) {
    final empty = required(value, label: 'Tahun kendaraan');
    if (empty != null) return empty;
    final year = int.tryParse(value!.trim());
    if (year == null) return 'Tahun harus berupa angka';
    if (year < 1900) return 'Tahun minimal 1900';
    if (year > DateTime.now().year + 1) return 'Tahun kendaraan tidak valid';
    return null;
  }

  static String? complaint(String? value) {
    final empty = required(value, label: 'Keluhan');
    if (empty != null) return empty;
    final length = value!.trim().length;
    if (length < 5) return 'Keluhan minimal 5 karakter';
    if (length > 1000) return 'Keluhan maksimal 1000 karakter';
    return null;
  }

  static String? cost(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized = value.replaceAll('.', '').replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null) return 'Biaya harus berupa angka';
    if (parsed < 0) return 'Biaya tidak boleh negatif';
    return null;
  }
}
