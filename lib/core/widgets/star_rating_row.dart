import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Displays 5 vector stars supporting full, half (`0.5`), and empty stars.
class StarRatingRow extends StatelessWidget {
  final double rating;
  final double size;
  final double spacing;
  final Color? activeColor;
  final Color? emptyColor;

  const StarRatingRow({
    super.key,
    required this.rating,
    this.size = 16,
    this.spacing = 1,
    this.activeColor,
    this.emptyColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filled = activeColor ?? AppColors.amber;
    final empty = emptyColor ??
        (isDark ? AppColors.darkTextMuted : AppColors.slate).withValues(alpha: 0.35);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final threshold = index + 1;
        final IconData icon;
        final Color color;
        if (rating >= threshold) {
          icon = Icons.star_rounded;
          color = filled;
        } else if (rating >= threshold - 0.5) {
          icon = Icons.star_half_rounded;
          color = filled;
        } else {
          icon = Icons.star_outline_rounded;
          color = empty;
        }

        return Padding(
          padding: EdgeInsets.only(right: index < 4 ? spacing : 0),
          child: Icon(icon, size: size, color: color),
        );
      }),
    );
  }
}
