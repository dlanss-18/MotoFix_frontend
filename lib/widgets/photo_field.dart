import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/photo_helper.dart';

/// Kotak pratinjau foto dengan aksi pilih/ganti/hapus.
class PhotoField extends StatelessWidget {
  const PhotoField({
    super.key,
    required this.label,
    required this.onPick,
    this.picked,
    this.existingUrl,
    this.onRemove,
    this.helperText = 'JPG, JPEG, atau PNG. Maksimal 2 MB.',
    this.isRequired = false,
  });

  final String label;
  final VoidCallback onPick;
  final PickedPhoto? picked;
  final String? existingUrl;
  final VoidCallback? onRemove;
  final String helperText;
  final bool isRequired;

  bool get _hasImage =>
      picked != null || (existingUrl != null && existingUrl!.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
          ],
        ),
        const SizedBox(height: 7),
        Container(
          height: 168,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _hasImage ? AppColors.border : AppColors.border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: _hasImage
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    if (picked != null)
                      Image.memory(picked!.bytes, fit: BoxFit.cover)
                    else
                      Image.network(
                        existingUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const _PhotoError(),
                      ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0),
                              Colors.black.withValues(alpha: 0.55),
                            ],
                          ),
                        ),
                        child: Row(
                          children: [
                            _PhotoAction(
                              icon: Icons.swap_horiz_rounded,
                              label: 'Ganti',
                              onTap: onPick,
                            ),
                            if (onRemove != null) ...[
                              const SizedBox(width: 8),
                              _PhotoAction(
                                icon: Icons.delete_outline_rounded,
                                label: 'Hapus',
                                onTap: onRemove!,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : InkWell(
                  onTap: onPick,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 44,
                        width: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.blueSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_photo_alternate_outlined,
                          color: AppColors.blue,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Tambahkan foto',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.blue,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 6),
        Text(
          picked != null
              ? '${picked!.name} • ${picked!.sizeInMb.toStringAsFixed(2)} MB'
              : helperText,
          style: const TextStyle(
            fontSize: 10.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PhotoAction extends StatelessWidget {
  const _PhotoAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.navy),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoError extends StatelessWidget {
  const _PhotoError();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.slateSoft,
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image_outlined,
              color: AppColors.textSecondary, size: 26),
          SizedBox(height: 6),
          Text(
            'Foto tidak dapat dimuat',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
