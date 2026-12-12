import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/scholar_level.dart';
import '../../core/widgets/aqentra_avatar.dart';
import '../../core/widgets/aqentra_bottom_nav.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/scholar_level_pill.dart';
import '../../core/widgets/status_pill.dart';
import '../../core/widgets/subject_pill.dart';
import '../../core/widgets/verified_badge.dart';
import '../../models/person_model.dart';
import '../../models/shop_item_model.dart';
import '../../state/app_state.dart';
import '../home/widgets/achievements_sheet.dart';
import '../home/widgets/campus_shop_sheet.dart';
import '../home/widgets/top_up_dialog.dart';
import 'public_profile_screen.dart';

class OwnProfileScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const OwnProfileScreen({
    super.key,
    this.onNavigate,
  });

  @override
  State<OwnProfileScreen> createState() => _OwnProfileScreenState();
}

class _OwnProfileScreenState extends State<OwnProfileScreen> {
  void _navigateTo(String route) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(route);
    } else {
      Navigator.of(context).pushNamed(route);
    }
  }

  void _onBottomNavTapped(int index) {
    final appState = AqentraScope.of(context);
    appState.setNavIndex(index);

    switch (index) {
      case 0:
        _navigateTo('/home');
        break;
      case 1:
        _navigateTo('/feed');
        break;
      case 2:
        _navigateTo('/tutoring');
        break;
      case 3:
        _navigateTo('/messages');
        break;
    }
  }

  void _handleSignOut(AppState appState) {
    appState.signOut();
    _navigateTo('/login');
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final user = appState.currentUser;

    final isDark =
        Theme.of(context).brightness == Brightness.dark || appState.isDarkMode;
    final canvasColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final cardBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;

    if (user == null) {
      return Scaffold(
        backgroundColor: canvasColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Not logged in',
                style: AppTypography.titleMedium.copyWith(color: primaryText),
              ),
              const SizedBox(height: 12),
              AqentraButton(
                label: 'Go to Login',
                variant: ButtonVariant.primary,
                onPressed: () => _navigateTo('/login'),
              ),
            ],
          ),
        ),
      );
    }

    final userQuestions = appState.questions.where((q) => q.authorId == user.id).length;
    final userAnswers = appState.answers.where((a) => a.authorId == user.id).length;
    final claimedAchievements = appState.achievements.where((a) => a.isClaimed).length;

    final levelInfo = ScholarLevelInfo.fromXp(user.xp);

    return Scaffold(
      backgroundColor: canvasColor,
      appBar: AppBar(
        backgroundColor: cardBg,
        foregroundColor: primaryText,
        elevation: 0,
        title: Text(
          'My Profile',
          style: AppTypography.titleLarge.copyWith(
            fontSize: 20,
            color: primaryText,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Profile Card
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: cardBg,
                border: Border(bottom: BorderSide(color: borderColor)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                children: [
                  AqentraAvatar(
                    name: user.displayName,
                    imageUrl: user.avatarUrl,
                    radius: 40,
                    showOnlineDot: true,
                    isOnline: true,
                    equippedCosmetic: user.equippedCosmetic,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          user.displayName,
                          style: AppTypography.displayMedium.copyWith(
                            fontSize: 22,
                            color: primaryText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (user.isVerified) ...[
                        const SizedBox(width: 6),
                        const VerifiedBadge(size: 20),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${user.academicLevel ?? "Student"} • ${user.schoolName ?? "Campus Network"}',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall.copyWith(color: mutedText),
                  ),
                  const SizedBox(height: 8),
                  ScholarLevelPill(xp: user.xp),
                  if (user.bio != null && user.bio!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      user.bio!,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 14,
                        color: primaryText,
                      ),
                    ),
                  ],
                  if (user.subjects.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: user.subjects
                          .map((s) => SubjectPill(subject: s, showPrefixHash: true))
                          .toList(),
                    ),
                  ],
                  if (user.equippedCosmetic != null) ...[
                    const SizedBox(height: 8),
                    Builder(
                      builder: (ctx) {
                        final cosmetic = appState.shopItems
                            .where((i) => i.id == user.equippedCosmetic)
                            .firstOrNull;
                        if (cosmetic == null) return const SizedBox.shrink();
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.amber.withValues(alpha: isDark ? 0.16 : 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.amber.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            '${cosmetic.icon} ${cosmetic.name}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isDark ? AppColors.amber : AppColors.amberDark,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  if (user.equippedBadges.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: user.equippedBadges.map((badgeId) {
                        final ach = appState.achievements
                            .where((a) => a.id == badgeId)
                            .firstOrNull;
                        if (ach == null) return const SizedBox.shrink();
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.blurple.withValues(alpha: isDark ? 0.16 : 0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.blurple.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(ach.icon, style: const TextStyle(fontSize: 12)),
                              const SizedBox(width: 5),
                              Text(
                                ach.title,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: primaryText,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: AqentraButton(
                          key: const Key('edit_profile_button'),
                          label: 'Edit Profile',
                          icon: Icons.edit_outlined,
                          variant: ButtonVariant.secondary,
                          isFullWidth: true,
                          isTactile: false,
                          onPressed: () => _navigateTo('/me/edit'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AqentraButton(
                          key: const Key('preview_public_profile_button'),
                          label: 'Public View',
                          icon: Icons.visibility_outlined,
                          variant: ButtonVariant.secondary,
                          isFullWidth: true,
                          isTactile: false,
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PublicProfileScreen(
                                  userId: user.id,
                                  onNavigate: widget.onNavigate,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // XP Gamification Card
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.emoji_events_outlined,
                              size: 18,
                              color: isDark ? AppColors.amber : AppColors.amberDark,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Lv.${levelInfo.level} · ${levelInfo.rankTitle}',
                                style: AppTypography.titleMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: primaryText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (appState.hasDoubleXpActive) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.amber.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '2× XP',
                                  style: TextStyle(
                                    color: isDark ? AppColors.amber : AppColors.amberDark,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${user.xp} XP total',
                        key: const Key('profile_xp_text'),
                        style: AppTypography.labelLarge.copyWith(
                          color: isDark ? AppColors.amber : AppColors.amberDark,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      key: const Key('profile_xp_progress_bar'),
                      value: levelInfo.progress,
                      minHeight: 7,
                      backgroundColor: isDark ? AppColors.darkCanvas : AppColors.slateExtraLight,
                      valueColor: AlwaysStoppedAnimation<Color>(levelInfo.rankColor),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${levelInfo.xpIntoLevel}/${levelInfo.xpForNextLevel} XP this level',
                        style: AppTypography.bodySmall.copyWith(color: mutedText),
                      ),
                      Text(
                        '${levelInfo.xpRemaining} XP to Lv.${levelInfo.level + 1}',
                        style: AppTypography.bodySmall.copyWith(
                          color: mutedText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 2x2 Stats Grid
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      label: 'Answers',
                      value: '$userAnswers',
                      icon: Icons.forum_outlined,
                      color: AppColors.blurple,
                      cardBg: cardBg,
                      borderColor: borderColor,
                      primaryText: primaryText,
                      mutedText: mutedText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildStatCard(
                      label: 'Questions',
                      value: '$userQuestions',
                      icon: Icons.help_outline_rounded,
                      color: AppColors.coral,
                      cardBg: cardBg,
                      borderColor: borderColor,
                      primaryText: primaryText,
                      mutedText: mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      label: 'Day Streak',
                      value: '${user.streakDays} days 🔥',
                      icon: Icons.local_fire_department_rounded,
                      color: AppColors.coral,
                      cardBg: cardBg,
                      borderColor: borderColor,
                      primaryText: primaryText,
                      mutedText: mutedText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildStatCard(
                      label: 'Rating',
                      value: '★ ${user.rating.toStringAsFixed(1)}',
                      icon: Icons.star_outline_rounded,
                      color: AppColors.emerald,
                      cardBg: cardBg,
                      borderColor: borderColor,
                      primaryText: primaryText,
                      mutedText: mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Section 2 (Fixed): Wallet & Perks
            _buildSectionLabel('Wallet & Perks', mutedText),
            const SizedBox(height: 8),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.toll_rounded,
                          size: 20,
                          color: isDark ? AppColors.amber : AppColors.amberDark,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Study coins',
                                style: AppTypography.bodySmall.copyWith(
                                  color: mutedText,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '${appState.coinsBalance} Coins',
                                style: AppTypography.titleMedium.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: primaryText,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => TopUpDialog.show(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkCanvas : AppColors.slateExtraLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Top up',
                              style: AppTypography.labelMedium.copyWith(
                                color: primaryText,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: borderColor),
                  _buildCleanRow(
                    icon: Icons.storefront_outlined,
                    iconColor: primaryText,
                    title: 'Campus Shop',
                    trailingText: '${appState.shopItems.length} items',
                    primaryText: primaryText,
                    mutedText: mutedText,
                    onTap: () => CampusShopSheet.show(context),
                  ),
                  Divider(height: 1, thickness: 1, indent: 48, color: borderColor),
                  _buildCleanRow(
                    icon: Icons.emoji_events_outlined,
                    iconColor: primaryText,
                    title: 'Scholar Achievements',
                    trailingText: '$claimedAchievements/${appState.achievements.length}',
                    primaryText: primaryText,
                    mutedText: mutedText,
                    onTap: () => AchievementsSheet.show(context),
                  ),
                  Divider(height: 1, thickness: 1, indent: 48, color: borderColor),
                  _buildCleanRow(
                    icon: Icons.push_pin_outlined,
                    iconColor: AppColors.blurple,
                    title: 'Public Badge Showcase',
                    trailingText: '${user.equippedBadges.length}/${AppState.maxEquippedBadges} equipped',
                    primaryText: primaryText,
                    mutedText: mutedText,
                    onTap: () => AchievementsSheet.show(context),
                  ),
                  if (appState.userInventory.isNotEmpty) ...[
                    Divider(height: 1, thickness: 1, color: borderColor),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My Inventory',
                            style: AppTypography.labelMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              color: mutedText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Builder(
                            builder: (ctx) {
                              final inventoryCounts = <String, int>{};
                              for (final id in appState.userInventory) {
                                inventoryCounts[id] = (inventoryCounts[id] ?? 0) + 1;
                              }
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: inventoryCounts.entries.map((entry) {
                                  final item = appState.shopItems.firstWhere(
                                    (i) => i.id == entry.key,
                                    orElse: () => ShopItem(
                                      id: entry.key,
                                      name: entry.key,
                                      description: '',
                                      costCoins: 0,
                                      icon: '📦',
                                      category: ShopCategory.booster,
                                    ),
                                  );
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: item.category == ShopCategory.cosmetic
                                        ? () => appState.equipCosmetic(item.id)
                                        : null,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: user.equippedCosmetic == item.id
                                            ? AppColors.amber.withValues(alpha: isDark ? 0.2 : 0.14)
                                            : canvasColor,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: user.equippedCosmetic == item.id
                                              ? AppColors.amber
                                              : borderColor,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            item.category == ShopCategory.cosmetic
                                                ? Icons.workspace_premium_outlined
                                                : Icons.bolt_rounded,
                                            size: 14,
                                            color: user.equippedCosmetic == item.id
                                                ? AppColors.amberDark
                                                : primaryText,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            user.equippedCosmetic == item.id
                                                ? '${item.name} · Equipped'
                                                : '${item.name} ×${entry.value}',
                                            style: AppTypography.bodySmall.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: primaryText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Learning Activity Section
            _buildSectionLabel('Activity', mutedText),
            const SizedBox(height: 8),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _buildCleanRow(
                    icon: Icons.help_outline_rounded,
                    iconColor: primaryText,
                    title: 'My Questions',
                    trailingText: '$userQuestions',
                    primaryText: primaryText,
                    mutedText: mutedText,
                    onTap: () => _navigateTo('/my-questions'),
                  ),
                  Divider(height: 1, thickness: 1, indent: 48, color: borderColor),
                  _buildCleanRow(
                    icon: Icons.chat_bubble_outline_rounded,
                    iconColor: primaryText,
                    title: 'Tutoring Chats & Files',
                    primaryText: primaryText,
                    mutedText: mutedText,
                    onTap: () => _navigateTo('/messages'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Account & Role Section
            _buildSectionLabel('Account', mutedText),
            const SizedBox(height: 8),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _buildTutorStatusRow(
                    user: user,
                    primaryText: primaryText,
                    mutedText: mutedText,
                  ),
                  Divider(height: 1, thickness: 1, indent: 48, color: borderColor),
                  _buildAppearanceRow(
                    appState: appState,
                    isDark: isDark,
                    canvasColor: canvasColor,
                    cardBg: cardBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                  ),
                  if (user.canModerate) ...[
                    Divider(height: 1, thickness: 1, indent: 48, color: borderColor),
                    _buildCleanRow(
                      key: const Key('profile_admin_tile'),
                      icon: user.isAdmin
                          ? Icons.admin_panel_settings_outlined
                          : Icons.shield_outlined,
                      iconColor: isDark ? AppColors.amber : AppColors.amberDark,
                      title: user.isAdmin ? 'Admin Panel' : 'Moderation Queue',
                      primaryText: primaryText,
                      mutedText: mutedText,
                      onTap: () => _navigateTo('/admin'),
                    ),
                  ],
                  Divider(height: 1, thickness: 1, indent: 48, color: borderColor),
                  _buildCleanRow(
                    key: const Key('profile_sign_out_tile'),
                    icon: Icons.logout_rounded,
                    iconColor: AppColors.coral,
                    title: 'Sign Out',
                    titleColor: AppColors.coral,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    onTap: () => _handleSignOut(appState),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
      bottomNavigationBar: AqentraBottomNav(
        currentIndex: -1,
        onTap: _onBottomNavTapped,
        unreadNotifications: appState.unreadNotificationCount,
        unreadChats: appState.unreadChatCount,
        onAskTap: () => _navigateTo('/ask'),
      ),
    );
  }

  Widget _buildSectionLabel(String label, Color mutedText) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        label,
        style: AppTypography.labelMedium.copyWith(
          color: mutedText,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.bodySmall.copyWith(color: mutedText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTypography.titleMedium.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: primaryText,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildCleanRow({
    Key? key,
    required IconData icon,
    required Color iconColor,
    required String title,
    String? trailingText,
    Color? titleColor,
    required Color primaryText,
    required Color mutedText,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: AppTypography.bodyMedium.copyWith(
                  color: titleColor ?? primaryText,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: 8),
              Text(
                trailingText,
                style: AppTypography.bodySmall.copyWith(
                  color: mutedText,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 18, color: mutedText),
          ],
        ),
      ),
    );
  }

  Widget _buildAppearanceRow({
    required AppState appState,
    required bool isDark,
    required Color canvasColor,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(
            isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
            size: 20,
            color: primaryText,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appearance',
                  style: AppTypography.bodyMedium.copyWith(
                    color: primaryText,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  isDark ? 'Obsidian Dark' : 'Clean Light',
                  style: AppTypography.bodySmall.copyWith(
                    color: mutedText,
                    fontSize: 11.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: canvasColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  key: const Key('profile_theme_light_btn'),
                  borderRadius: BorderRadius.circular(7),
                  onTap: () => appState.setDarkMode(false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: !isDark ? AppColors.blurple : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      'Light',
                      style: AppTypography.labelMedium.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: !isDark ? Colors.white : mutedText,
                      ),
                    ),
                  ),
                ),
                InkWell(
                  key: const Key('profile_theme_dark_btn'),
                  borderRadius: BorderRadius.circular(7),
                  onTap: () => appState.setDarkMode(true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.blurple : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      'Dark',
                      style: AppTypography.labelMedium.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : mutedText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTutorStatusRow({
    required Person user,
    required Color primaryText,
    required Color mutedText,
  }) {
    if (user.isTutor) {
      return InkWell(
        key: const Key('profile_verified_tutor_row'),
        onTap: () => _navigateTo('/tutoring'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.verified_rounded, size: 20, color: AppColors.emerald),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Verified Campus Tutor',
                  style: AppTypography.bodyMedium.copyWith(
                    color: primaryText,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              const StatusPill(label: 'Verified', color: AppColors.emerald),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, size: 18, color: mutedText),
            ],
          ),
        ),
      );
    } else if (user.isTutorPending) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            const Icon(Icons.pending_actions_rounded, size: 20, color: AppColors.amberDark),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Tutor Application',
                style: AppTypography.bodyMedium.copyWith(
                  color: primaryText,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            const StatusPill(label: 'Pending Review', color: AppColors.amberDark),
          ],
        ),
      );
    } else {
      return _buildCleanRow(
        icon: Icons.school_outlined,
        iconColor: AppColors.blurple,
        title: 'Become a Campus Tutor',
        primaryText: primaryText,
        mutedText: mutedText,
        onTap: () => _navigateTo('/verify-tutor'),
      );
    }
  }
}
