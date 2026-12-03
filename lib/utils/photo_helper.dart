import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config/api_config.dart';
import 'app_colors.dart';

/// Foto yang sudah dipilih dan siap dikirim ke backend.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;

  double get sizeInMb => bytes.lengthInBytes / (1024 * 1024);
}

class PhotoPickException implements Exception {
  PhotoPickException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Pilih foto dari galeri atau kamera, lalu validasi format dan ukuran
/// sebelum dikirim. Backend tetap memvalidasi ulang isi file.
///
/// Default mengikuti foto kendaraan/servis (JPG/JPEG/PNG, maks 2 MB).
/// Foto produk memakai batas 5 MB dan dukungan WEBP.
Future<PickedPhoto?> pickPhoto(
  BuildContext context, {
  int maxSizeBytes = ApiConfig.maxPhotoSizeBytes,
  List<String> allowedExtensions = ApiConfig.allowedPhotoExtensions,
  double maxWidth = 1600,
  int imageQuality = 82,
}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 4,
              width: 36,
              margin: const EdgeInsets.only(bottom: 10, top: 4),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: AppColors.blue),
              title: const Text(
                'Pilih dari galeri',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
              ),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            ListTile(
              leading:
                  const Icon(Icons.photo_camera_outlined, color: AppColors.blue),
              title: const Text(
                'Ambil foto',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
              ),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    ),
  );

  if (source == null) return null;

  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: maxWidth,
      imageQuality: imageQuality,
      requestFullMetadata: false,
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    if (bytes.lengthInBytes > maxSizeBytes) {
      final maxMb = maxSizeBytes / (1024 * 1024);
      final maxLabel = maxMb == maxMb.roundToDouble()
          ? maxMb.toStringAsFixed(0)
          : maxMb.toStringAsFixed(1);
      throw PhotoPickException(
        'Ukuran foto ${(bytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(2)} MB. '
        'Maksimal $maxLabel MB.',
      );
    }

    final name = file.name.isEmpty ? 'photo.jpg' : file.name;
    final dot = name.lastIndexOf('.');
    final extension =
        dot == -1 ? '' : name.substring(dot + 1).toLowerCase();

    if (!allowedExtensions.contains(extension)) {
      final formats = allowedExtensions
          .map((item) => item.toUpperCase())
          .join(', ');
      throw PhotoPickException('Format foto harus $formats.');
    }

    return PickedPhoto(bytes: bytes, name: name);
  } catch (error) {
    if (error is PhotoPickException) rethrow;
    throw PhotoPickException(
      'Tidak dapat mengambil foto. Periksa izin galeri/kamera.',
    );
  }
}
