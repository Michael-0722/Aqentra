import 'package:flutter/material.dart';
import '../utils/scholar_level.dart';

class ScholarLevelPill extends StatelessWidget {
  final int xp;
  final bool compact;

  const ScholarLevelPill({
    super.key,
    required this.xp,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final info = ScholarLevelInfo.fromXp(xp);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark
        ? Color.lerp(info.rankColor, Colors.white, 0.25)!
        : info.rankColor;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        color: info.rankColor.withValues(alpha: isDark ? 0.18 : 0.11),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: info.rankColor.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            info.rankEmoji,
            style: TextStyle(fontSize: compact ? 10 : 11.5),
          ),
          const SizedBox(width: 4),
          Text(
            compact
                ? 'Lv.${info.level}'
                : 'Lv.${info.level} · ${info.rankTitle}',
            style: TextStyle(
              color: fg,
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
