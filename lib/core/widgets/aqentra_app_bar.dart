import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'aqentra_avatar.dart';
import 'aqentra_logo.dart';
import 'spotlight_search_modal.dart';
import '../../features/home/widgets/campus_shop_sheet.dart';
import '../../state/app_state.dart';

class AqentraAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final bool showLogo;
  final bool showMascotPrefix;
  final Widget? titlePrefix;
  final int? streak;
  final int? xp;
  final int? coins;
  final VoidCallback? onCoinsTap;
  final VoidCallback? onShopTap;
  final int unreadNotifications;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onAvatarTap;
  final String? avatarUrl;
  final String? userName;
  final List<Widget>? actions;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final bool showSearch;

  const AqentraAppBar({
    super.key,
    this.title,
    this.showLogo = false,
    this.showMascotPrefix = false,
    this.titlePrefix,
    this.streak,
    this.xp,
    this.coins,
    this.onCoinsTap,
    this.onShopTap,
    this.unreadNotifications = 0,
    this.onNotificationTap,
    this.onAvatarTap,
    this.avatarUrl,
    this.userName,
    this.actions,
    this.leading,
    this.automaticallyImplyLeading = false,
    this.showSearch = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  Widget _buildMascotPrefix() {
    // Matches AqentraLogo(iconSize: 22) dimensions (22 + 12 = 34) so the Archie badge stays anchored across tabs.
    return ClipRRect(
      key: const Key('app_bar_mascot_prefix'),
      borderRadius: BorderRadius.circular(12),
      child: Image.asset(
        'assets/icon/app_icon.png',
        width: 34,
        height: 34,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.blurple.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.school_rounded,
            size: 20,
            color: AppColors.blurple,
          ),
        ),
      ),
    );
  }

  Widget? _buildTitle(Color primaryTextColor) {
    if (showLogo) {
      return const FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: AqentraLogo(iconSize: 20, fontSize: 18, useAppIcon: true),
      );
    }
    if (title == null) return null;

    final prefix = titlePrefix ?? (showMascotPrefix ? _buildMascotPrefix() : null);
    final titleText = Text(
      title!,
      style: AppTypography.titleLarge.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: primaryTextColor,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    if (prefix == null) return titleText;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        prefix,
        const SizedBox(width: 10),
        Flexible(child: titleText),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final bgColor = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight.withValues(alpha: 0.6);

    return AppBar(
      elevation: 0,
      backgroundColor: bgColor,
      foregroundColor: primaryTextColor,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: leading != null || automaticallyImplyLeading,
      leading: leading,
      titleSpacing: (leading == null && !automaticallyImplyLeading) ? 16 : NavigationToolbar.kMiddleSpacing,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          color: borderColor,
          height: 1,
        ),
      ),
      title: _buildTitle(primaryTextColor),
      actions: [
        ...?actions,
        if (coins != null) ...[
          InkWell(
            key: const Key('app_bar_coins_pill'),
            borderRadius: BorderRadius.circular(16),
            onTap: onCoinsTap,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? AppColors.amber.withValues(alpha: 0.18) : AppColors.amberLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.amber.withValues(alpha: isDark ? 0.35 : 0.4),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.toll_rounded,
                    size: 14,
                    color: isDark ? AppColors.amber : AppColors.amberDark,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$coins',
                    style: AppTypography.labelPill.copyWith(
                      color: isDark ? AppColors.amber : AppColors.amberDark,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
        if (onShopTap != null)
          IconButton(
            key: const Key('app_bar_shop_button'),
            tooltip: 'Campus Shop',
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: Icon(Icons.storefront_outlined, color: primaryTextColor, size: 21),
            onPressed: onShopTap,
          ),
        if (streak != null && streak! > 0) ...[
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '🔥 $streak-Day Study Streak! Log in daily to keep the flame burning.',
                        style: const TextStyle(color: Colors.white),
                      ),
                      backgroundColor: AppColors.coral,
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.coral.withValues(alpha: 0.18) : AppColors.coralLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.coral.withValues(alpha: isDark ? 0.35 : 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.local_fire_department_rounded, size: 14, color: AppColors.coral),
                      const SizedBox(width: 4),
                      Text(
                        '$streak',
                        style: AppTypography.labelPill.copyWith(
                          color: AppColors.coral,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            if (xp != null) ...[
              Container(
                margin: const EdgeInsets.symmetric(vertical: 10),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.amber.withValues(alpha: 0.18) : AppColors.amberLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.amber.withValues(alpha: isDark ? 0.35 : 0.4),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: isDark ? AppColors.amber : AppColors.amberDark,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$xp XP',
                      style: AppTypography.labelPill.copyWith(
                        color: isDark ? AppColors.amber : AppColors.amberDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
            ],
            if (showSearch)
              IconButton(
                key: const Key('global_spotlight_search_button'),
                tooltip: 'Spotlight Search (Ctrl+K)',
                padding: const EdgeInsets.all(6),
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                icon: Icon(Icons.search_rounded, color: primaryTextColor, size: 21),
                onPressed: () => SpotlightSearchModal.show(context),
              ),
            if (onShopTap != null)
              Builder(
                builder: (ctx) {
                  final bagCount = AqentraScope.maybeOf(ctx)?.userInventory.length ?? 0;
                  return IconButton(
                    key: const Key('app_bar_inventory_button'),
                    tooltip: 'My Bag ($bagCount)',
                    padding: const EdgeInsets.all(6),
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(Icons.backpack_outlined, color: primaryTextColor, size: 21),
                        if (bagCount > 0)
                          Positioned(
                            right: -3,
                            top: -3,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: AppColors.blurple,
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                              alignment: Alignment.center,
                              child: Text(
                                bagCount > 9 ? '9+' : '$bagCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    onPressed: () => CampusShopSheet.show(ctx, initialCategory: 'My Bag'),
                  );
                },
              ),
            if (onNotificationTap != null)
              IconButton(
                key: const Key('app_bar_notifications_button'),
                onPressed: onNotificationTap,
                padding: const EdgeInsets.all(6),
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(Icons.notifications_none_rounded, color: primaryTextColor, size: 22),
                    if (unreadNotifications > 0)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: AppColors.coral,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                          alignment: Alignment.center,
                          child: Text(
                            unreadNotifications > 9 ? '9+' : '$unreadNotifications',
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
              ),
            Builder(
              builder: (ctx) {
                final appState = AqentraScope.maybeOf(ctx);
                if (appState == null) return const SizedBox.shrink();
                return IconButton(
                  key: const Key('theme_mode_toggle_button'),
                  tooltip: appState.isDarkMode ? 'Day Campus Mode' : 'Obsidian Night Mode',
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  icon: Icon(
                    appState.isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
                    color: appState.isDarkMode ? AppColors.amber : primaryTextColor,
                    size: 20,
                  ),
                  onPressed: () => appState.toggleDarkMode(),
                );
              },
            ),
            if (userName != null) ...[
              Builder(
                builder: (ctx) {
                  final equippedCosmetic = AqentraScope.of(ctx).currentUser?.equippedCosmetic;
                  return GestureDetector(
                    onTap: onAvatarTap,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 14, left: 4),
                      child: AqentraAvatar(
                        imageUrl: avatarUrl,
                        name: userName!,
                        radius: 16,
                        equippedCosmetic: equippedCosmetic,
                      ),
                    ),
                  );
                },
              ),
            ] else
              const SizedBox(width: 8),
          ],
    );
  }
}
