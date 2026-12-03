import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// Logo MotoFix: tanda bengkel dengan aksen oranye.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 56,
    this.dark = true,
    this.showWordmark = false,
    this.wordmarkColor,
  });

  final double size;
  final bool dark;
  final bool showWordmark;
  final Color? wordmarkColor;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: dark ? Colors.white : AppColors.navy,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.18),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.two_wheeler_rounded,
            size: size * 0.52,
            color: dark ? AppColors.navy : Colors.white,
          ),
          Positioned(
            right: size * 0.16,
            bottom: size * 0.16,
            child: Container(
              height: size * 0.2,
              width: size * 0.2,
              decoration: const BoxDecoration(
                color: AppColors.orange,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 12),
        Text(
          'MotoFix',
          style: TextStyle(
            fontSize: size * 0.45,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: wordmarkColor ?? (dark ? Colors.white : AppColors.navy),
          ),
        ),
      ],
    );
  }
}
