import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Campus Social Bottom Navigation Bar — 4 Core Modules + Center Ask CTA
/// Layout: [Home] [Feed] [+ Ask] [Tutors] [Chats]
/// Study Materials are integrated inside Tutoring Chats.
/// Profile ("Me") is accessed from the top header avatar;
/// Alerts ("Notifications") is accessed from the top header bell.
class AqentraBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int unreadNotifications;
  final int unreadChats;
  final VoidCallback? onAskTap;

  const AqentraBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadNotifications = 0,
    this.unreadChats = 0,
    this.onAskTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight.withValues(alpha: 0.8);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          top: BorderSide(color: borderColor, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
          child: Row(
            children: [
              Expanded(
                child: _buildNavItem(
                  index: 0,
                  label: 'Home',
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  isDark: isDark,
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  index: 1,
                  label: 'Feed',
                  icon: Icons.dynamic_feed_outlined,
                  activeIcon: Icons.dynamic_feed_rounded,
                  isDark: isDark,
                ),
              ),
              Expanded(
                child: _buildCenterAskItem(context),
              ),
              Expanded(
                child: _buildNavItem(
                  index: 2,
                  label: 'Tutors',
                  icon: Icons.school_outlined,
                  activeIcon: Icons.school_rounded,
                  isDark: isDark,
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  index: 3,
                  label: 'Chats',
                  icon: Icons.chat_bubble_outline_rounded,
                  activeIcon: Icons.chat_bubble_rounded,
                  badgeCount: unreadChats,
                  isDark: isDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCenterAskItem(BuildContext context) {
    return InkWell(
      key: const Key('nav_item_Ask'),
      onTap: () {
        if (onAskTap != null) {
          onAskTap!();
        } else {
          Navigator.of(context).pushNamed('/ask');
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.blurple,
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.blurpleBevel,
                    offset: Offset(0, 2),
                    blurRadius: 0,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Ask',
              style: AppTypography.labelPill.copyWith(
                color: AppColors.blurple,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
    required bool isDark,
    int badgeCount = 0,
  }) {
    final isSelected = currentIndex == index;
    final unselectedColor = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final color = isSelected ? AppColors.blurple : unselectedColor;

    return InkWell(
      key: Key('nav_item_$label'),
      onTap: () => onTap(index),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isSelected ? activeIcon : icon,
                  color: color,
                  size: 23,
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -7,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppColors.coral,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
                      alignment: Alignment.center,
                      child: Text(
                        badgeCount > 9 ? '9+' : '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: AppTypography.labelPill.copyWith(
                color: color,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
