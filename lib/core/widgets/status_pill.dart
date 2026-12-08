import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class StatusPill extends StatelessWidget {
  final String label;
  final Color? color;
  final Color? backgroundColor;
  final IconData? icon;

  const StatusPill({
    super.key,
    required this.label,
    this.color,
    this.backgroundColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color effectiveColor = color ?? AppColors.blurple;
    Color effectiveBg = backgroundColor ?? effectiveColor.withValues(alpha: isDark ? 0.2 : 0.12);

    final normalized = label.toLowerCase().trim();
    if (color == null && backgroundColor == null) {
      if (normalized.contains('best') || normalized.contains('verified') || normalized.contains('accepted') || normalized.contains('completed')) {
        effectiveColor = AppColors.emerald;
        effectiveBg = isDark ? AppColors.emerald.withValues(alpha: 0.2) : AppColors.emeraldLight;
      } else if (normalized.contains('pending') || normalized.contains('open')) {
        effectiveColor = isDark ? AppColors.amber : AppColors.amberDark;
        effectiveBg = isDark ? AppColors.amber.withValues(alpha: 0.2) : AppColors.amberLight;
      } else if (normalized.contains('cancel') || normalized.contains('reject') || normalized.contains('closed')) {
        effectiveColor = AppColors.coral;
        effectiveBg = isDark ? AppColors.coral.withValues(alpha: 0.2) : AppColors.coralLight;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(AppColors.pillRadius),
        border: Border.all(color: effectiveColor.withValues(alpha: 0.2), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: effectiveColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.labelPill.copyWith(
              color: effectiveColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
