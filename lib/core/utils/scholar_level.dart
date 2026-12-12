import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class ScholarLevelInfo {
  final int level;
  final int totalXp;
  final int xpIntoLevel;
  final int xpForNextLevel;
  final String rankTitle;
  final String rankEmoji;
  final Color rankColor;

  const ScholarLevelInfo({
    required this.level,
    required this.totalXp,
    required this.xpIntoLevel,
    required this.xpForNextLevel,
    required this.rankTitle,
    required this.rankEmoji,
    required this.rankColor,
  });

  int get xpRemaining => (xpForNextLevel - xpIntoLevel).clamp(0, xpForNextLevel);

  double get progress =>
      xpForNextLevel <= 0 ? 1.0 : (xpIntoLevel / xpForNextLevel).clamp(0.0, 1.0);

  /// XP required to advance from [level] to [level] + 1.
  /// Scales smoothly: Lv 1->2 = 100 XP, Lv 2->3 = 150 XP, +50 XP per level.
  static int xpRequiredForLevel(int level) {
    final safeLevel = level < 1 ? 1 : level;
    return 100 + (safeLevel - 1) * 50;
  }

  static (String title, String emoji, Color color) rankForLevel(int level) {
    if (level >= 12) {
      return ('Campus Luminary', '👑', AppColors.coral);
    }
    if (level >= 8) {
      return ('Dean\'s Lister', '🏅', AppColors.amberDark);
    }
    if (level >= 5) {
      return ('Peer Scholar', '🎓', const Color(0xFF8B5CF6));
    }
    if (level >= 3) {
      return ('Campus Contributor', '📘', AppColors.blurple);
    }
    return ('Freshman Explorer', '🌱', AppColors.emerald);
  }

  factory ScholarLevelInfo.fromXp(int xp) {
    final safeXp = xp < 0 ? 0 : xp;
    var level = 1;
    var remaining = safeXp;
    while (true) {
      final needed = xpRequiredForLevel(level);
      if (remaining < needed) {
        final (title, emoji, color) = rankForLevel(level);
        return ScholarLevelInfo(
          level: level,
          totalXp: safeXp,
          xpIntoLevel: remaining,
          xpForNextLevel: needed,
          rankTitle: title,
          rankEmoji: emoji,
          rankColor: color,
        );
      }
      remaining -= needed;
      level++;
    }
  }
}
