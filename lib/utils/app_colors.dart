import 'package:flutter/material.dart';

/// Palet warna MotoFix.
///
/// Semua halaman memakai konstanta ini agar tampilan konsisten dan
/// perubahan tema cukup dilakukan di satu tempat.
class AppColors {
  AppColors._();

  // Warna utama
  static const Color navy = Color(0xFF101828);
  static const Color blue = Color(0xFF2563EB);
  static const Color orange = Color(0xFFF59E0B);

  // Permukaan
  static const Color background = Color(0xFFF8FAFC);
  static const Color card = Color(0xFFFFFFFF);

  // Teks
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);

  // Pendukung
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFF1F5F9);
  static const Color success = Color(0xFF16A34A);
  static const Color danger = Color(0xFFDC2626);
  static const Color warning = Color(0xFFD97706);
  static const Color info = Color(0xFF0EA5E9);

  // Latar lembut untuk badge dan ikon
  static const Color blueSoft = Color(0xFFDBEAFE);
  static const Color orangeSoft = Color(0xFFFEF3C7);
  static const Color greenSoft = Color(0xFFDCFCE7);
  static const Color redSoft = Color(0xFFFEE2E2);
  static const Color slateSoft = Color(0xFFF1F5F9);

  /// Warna status pesanan servis (sesuai enum backend).
  static Color forServiceStatus(String status) {
    switch (status) {
      case 'menunggu':
        return orange;
      case 'dikerjakan':
        return blue;
      case 'selesai':
        return success;
      default:
        return textSecondary;
    }
  }

  /// Warna latar badge status.
  static Color softForServiceStatus(String status) {
    switch (status) {
      case 'menunggu':
        return orangeSoft;
      case 'dikerjakan':
        return blueSoft;
      case 'selesai':
        return greenSoft;
      default:
        return slateSoft;
    }
  }
}
