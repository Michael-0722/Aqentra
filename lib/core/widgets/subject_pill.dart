import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class SubjectPill extends StatelessWidget {
  final String subject;
  final bool isSelected;
  final VoidCallback? onTap;
  final bool showPrefixHash;
  final String? emoji;

  const SubjectPill({
    super.key,
    required this.subject,
    this.isSelected = false,
    this.onTap,
    this.showPrefixHash = true,
    this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveLabel = showPrefixHash && !subject.startsWith('#')
        ? '#$subject'
        : subject;

    final bgColor = isSelected
        ? AppColors.blurple
        : (isDark ? AppColors.darkCardBg : AppColors.cardBg);
    final textColor = isSelected
        ? Colors.white
        : (isDark ? AppColors.darkText : AppColors.obsidian);
    final borderColor = isSelected
        ? AppColors.blurple
        : (isDark ? AppColors.darkBorder : AppColors.slateLight);

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (emoji != null && emoji!.isNotEmpty) ...[
          Text(emoji!, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 5),
        ],
        Text(
          effectiveLabel,
          style: AppTypography.labelPill.copyWith(
            color: textColor,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );

    if (onTap == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppColors.pillRadius),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: content,
      );
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppColors.pillRadius),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.blurple.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: content,
      ),
    );
  }
}
