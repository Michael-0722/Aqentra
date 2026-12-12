import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/achievement_model.dart';
import '../../../state/app_state.dart';

class AchievementsSheet extends StatefulWidget {
  const AchievementsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const AchievementsSheet(),
    );
  }

  @override
  State<AchievementsSheet> createState() => _AchievementsSheetState();
}

class _AchievementsSheetState extends State<AchievementsSheet> {
  String _selectedCategory = 'All';
  bool _refreshed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_refreshed) {
      _refreshed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          AqentraScope.of(context).refreshAchievements();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final cardColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;

    final completedCount = appState.achievements.where((a) => a.isClaimed).length;
    final claimableCount = appState.achievements.where((a) => a.canClaim).length;
    final equippedBadges = appState.currentUser?.equippedBadges ?? const [];

    final filteredAchievements = appState.achievements.where((ach) {
      if (_selectedCategory == 'Q&A') return ach.category == AchievementCategory.qna;
      if (_selectedCategory == 'Tutoring') return ach.category == AchievementCategory.tutoring;
      if (_selectedCategory == 'Streaks') return ach.category == AchievementCategory.streak;
      if (_selectedCategory == 'Campus') return ach.category == AchievementCategory.campus;
      return true;
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: mutedText.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.amber.withValues(alpha: 0.16)
                        : AppColors.amberLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    size: 22,
                    color: isDark ? AppColors.amber : AppColors.amberDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Scholar Achievements',
                        style: AppTypography.titleLarge.copyWith(
                          color: primaryText,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        '$completedCount of ${appState.achievements.length} Badges Unlocked'
                        '${claimableCount > 0 ? " • $claimableCount ready to claim!" : ""}',
                        style: TextStyle(
                          color: claimableCount > 0 ? AppColors.amberDark : mutedText,
                          fontSize: 11,
                          fontWeight: claimableCount > 0 ? FontWeight.w700 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: mutedText),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // Public Showcase Summary
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.workspace_premium_rounded,
                    size: 16,
                    color: AppColors.blurple,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Public Showcase (${equippedBadges.length}/${AppState.maxEquippedBadges}): '
                      '${equippedBadges.isEmpty ? "Tap Equip on claimed badges to display them" : equippedBadges.map((id) => appState.achievements.where((a) => a.id == id).map((a) => "${a.icon} ${a.title}").firstOrNull ?? id).join(" · ")}',
                      style: TextStyle(
                        color: equippedBadges.isEmpty ? mutedText : primaryText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Category Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              children: ['All', 'Q&A', 'Tutoring', 'Streaks', 'Campus'].map((cat) {
                final isSelected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (val) => setState(() => _selectedCategory = cat),
                    selectedColor: AppColors.blurple,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : primaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    backgroundColor: cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: isSelected ? AppColors.blurple : borderColor),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 6),

          // Achievements List
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
              itemCount: filteredAchievements.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (ctx, idx) {
                final ach = filteredAchievements[idx];

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ach.canClaim
                        ? AppColors.amber.withValues(alpha: isDark ? 0.18 : 0.08)
                        : cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: ach.canClaim
                          ? AppColors.amber.withValues(alpha: 0.6)
                          : borderColor,
                      width: ach.canClaim ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkCardBg : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: borderColor),
                            ),
                            alignment: Alignment.center,
                            child: Text(ach.icon, style: const TextStyle(fontSize: 20)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ach.title,
                                  style: TextStyle(
                                    color: primaryText,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  ach.description,
                                  style: TextStyle(color: mutedText, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (ach.isClaimed)
                            Builder(
                              builder: (ctx) {
                                final isEquipped = equippedBadges.contains(ach.id);
                                return InkWell(
                                  key: Key('equip_achievement_${ach.id}'),
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    final ok = appState.toggleEquippedBadge(ach.id);
                                    if (!ok && context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Max 3 badges can be showcased. Tap an equipped badge to remove it first.',
                                          ),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: isEquipped
                                          ? AppColors.blurple.withValues(alpha: 0.16)
                                          : AppColors.emerald.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isEquipped
                                            ? AppColors.blurple
                                            : AppColors.emerald.withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isEquipped
                                              ? Icons.push_pin_rounded
                                              : Icons.add_circle_outline_rounded,
                                          color: isEquipped ? AppColors.blurple : AppColors.emerald,
                                          size: 13,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          isEquipped ? 'Equipped' : 'Equip',
                                          style: TextStyle(
                                            color: isEquipped ? AppColors.blurple : AppColors.emerald,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            )
                          else if (ach.canClaim)
                            ElevatedButton(
                              key: Key('claim_achievement_${ach.id}'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.amber,
                                foregroundColor: AppColors.obsidian,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () {
                                final success = appState.claimAchievement(ach.id);
                                if (success) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Unlocked ${ach.title}: +${ach.rewardXp} XP and +${ach.rewardCoins} pts added.',
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                      ),
                                      backgroundColor: AppColors.emerald,
                                      behavior: SnackBarBehavior.floating,
                                      duration: const Duration(seconds: 3),
                                    ),
                                  );
                                }
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Claim +${ach.rewardCoins} pts',
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
                                  ),
                                ],
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.darkCardBg : AppColors.slateLight.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${ach.currentProgress}/${ach.targetProgress}',
                                style: TextStyle(color: mutedText, fontSize: 10, fontWeight: FontWeight.w700),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Progress Bar & Rewards Footer
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: ach.progressFraction,
                                minHeight: 5,
                                backgroundColor: isDark ? AppColors.darkCardBg : AppColors.slateLight,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  ach.isCompleted ? AppColors.emerald : AppColors.blurple,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '+${ach.rewardXp} XP · +${ach.rewardCoins} pts',
                            style: TextStyle(
                              color: ach.canClaim ? AppColors.amberDark : mutedText,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
