import 'package:flutter/material.dart';

/// Akses global untuk navigasi dan pesan, dipakai saat sesi berakhir
/// dari dalam service (di luar widget tree).
class SessionEvents {
  SessionEvents._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  /// Tutup semua halaman yang terbuka dan kembali ke root.
  static void resetToRoot() {
    navigatorKey.currentState?.popUntil((route) => route.isFirst);
  }

  static void showMessage(String message, {bool isError = false}) {
    final messenger = messengerKey.currentState;
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: isError ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC),
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}
