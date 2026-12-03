import 'package:flutter/material.dart';

import '../models/service_order_model.dart';
import '../utils/app_colors.dart';

/// Badge berwarna untuk status pesanan servis.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final String status;
  final bool compact;

  IconData get _icon {
    switch (status) {
      case ServiceStatus.waiting:
        return Icons.schedule_rounded;
      case ServiceStatus.inProgress:
        return Icons.build_circle_outlined;
      case ServiceStatus.done:
        return Icons.check_circle_outline_rounded;
      default:
        return Icons.circle_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forServiceStatus(status);
    final soft = AppColors.softForServiceStatus(status);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: compact ? 12 : 13, color: color),
          const SizedBox(width: 5),
          Text(
            ServiceStatus.label(status),
            style: TextStyle(
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
