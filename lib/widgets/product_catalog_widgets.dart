import 'package:flutter/material.dart';

import '../models/product_model.dart';
import '../utils/app_colors.dart';

/// Ikon kategori sparepart, dipakai juga sebagai fallback foto produk.
IconData productCategoryIcon(String slug) {
  switch (slug) {
    case 'oli-mesin':
      return Icons.oil_barrel_outlined;
    case 'busi-motor':
      return Icons.electric_bolt_outlined;
    case 'kampas-rem':
      return Icons.album_outlined;
    case 'filter-udara':
      return Icons.air_outlined;
    case 'aki-motor':
      return Icons.battery_charging_full_outlined;
    case 'ban-motor':
      return Icons.trip_origin_outlined;
    case 'rantai-dan-gear':
      return Icons.settings_outlined;
    default:
      return Icons.inventory_2_outlined;
  }
}

/// Foto produk dari backend dengan fallback ikon kategori.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.product,
    this.fit = BoxFit.cover,
    this.iconSize = 34,
  });

  final ProductModel product;
  final BoxFit fit;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: AppColors.slateSoft,
      alignment: Alignment.center,
      child: Icon(
        productCategoryIcon(product.categorySlug),
        size: iconSize,
        color: AppColors.textSecondary,
      ),
    );

    final url = product.photoUrl;
    if (url == null) return fallback;

    return Image.network(
      url,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: AppColors.slateSoft,
          alignment: Alignment.center,
          child: const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
    );
  }
}

/// Indikator ketersediaan produk: tersedia atau habis.
class ProductAvailabilityBadge extends StatelessWidget {
  const ProductAvailabilityBadge({
    super.key,
    required this.available,
    this.compact = false,
  });

  final bool available;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = available ? AppColors.success : AppColors.danger;
    final background = available ? AppColors.greenSoft : AppColors.redSoft;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 6,
            width: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            available ? 'Tersedia' : 'Habis',
            style: TextStyle(
              fontSize: compact ? 9 : 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
