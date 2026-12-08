import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class AqentraLogo extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  final Color? color;
  final bool showSubtitle;
  final String? subtitleText;
  final bool useAppIcon;

  const AqentraLogo({
    super.key,
    this.iconSize = 36,
    this.fontSize = 28,
    this.color,
    this.showSubtitle = false,
    this.subtitleText,
    this.useAppIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppColors.blurple;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (useAppIcon)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/icon/app_icon.png',
                  width: iconSize + 12,
                  height: iconSize + 12,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: effectiveColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.school_rounded,
                      size: iconSize,
                      color: effectiveColor,
                    ),
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: effectiveColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.school_rounded,
                  size: iconSize,
                  color: effectiveColor,
                ),
              ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'Aqentra',
                style: AppTypography.displayLarge.copyWith(
                  fontSize: fontSize,
                  color: effectiveColor,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        if (showSubtitle) ...[
          const SizedBox(height: 6),
          Text(
            subtitleText ?? 'Campus Peer Tutoring',
            style: AppTypography.bodySmall.copyWith(
              fontSize: 13,
              color: effectiveColor.withValues(alpha: 0.75),
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ],
    );
  }
}
