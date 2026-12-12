import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_avatar.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/network_status_widgets.dart';
import '../../core/widgets/question_image_gallery.dart';
import '../../core/widgets/status_pill.dart';
import '../../core/widgets/subject_pill.dart';
import '../../core/widgets/verified_badge.dart';
import '../../models/admin_model.dart';
import '../../models/person_model.dart';
import '../../state/app_state.dart';

class AdminScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const AdminScreen({
    super.key,
    this.onNavigate,
  });

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _navIndex = 0;
  String _userSearchQuery = '';
  String _userRoleFilter = 'All';
  final TextEditingController _feeController = TextEditingController();
  bool _feeInitialized = false;

  @override
  void dispose() {
    _feeController.dispose();
    super.dispose();
  }

  void _navigateTo(String route) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(route);
    } else {
      Navigator.of(context).pushNamed(route);
    }
  }

  void _popOrNavigate() {
    if (Navigator.canPop(context)) {
      Navigator.of(context).pop();
    } else {
      _navigateTo('/me');
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final user = appState.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark || appState.isDarkMode;
    final canvasColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final cardBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;

    // Strict 403 access control check (Platform Admins + Campus Moderators)
    final bool isAuthorized = user != null && (user.canModerate || user.role == 'admin' || user.role == 'moderator');
    final bool isModOnly = user != null && user.isModerator && !user.isAdmin;

    if (!isAuthorized) {
      return _buildForbiddenScreen(
        canvasColor: canvasColor,
        primaryText: primaryText,
        mutedText: mutedText,
      );
    }

    if (!_feeInitialized) {
      _feeController.text = appState.platformFeePercent.toStringAsFixed(0);
      _feeInitialized = true;
    }

    final pendingApps = appState.tutorApplications.where((a) => a.status == 'pending').length;
    final pendingReports = appState.reports.where((r) => r.status == 'pending').length;
    final pendingPayouts = appState.pendingWithdrawals.length;

    return Scaffold(
      backgroundColor: canvasColor,
      appBar: AppBar(
        backgroundColor: cardBg,
        foregroundColor: primaryText,
        elevation: 0,
        automaticallyImplyLeading: Navigator.canPop(context),
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: primaryText),
                onPressed: _popOrNavigate,
              )
            : Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      width: 32,
                      height: 32,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.blurple.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.admin_panel_settings_rounded, color: AppColors.blurple, size: 20),
                      ),
                    ),
                  ),
                ),
              ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                'Admin & Moderation',
                style: AppTypography.titleLarge.copyWith(fontSize: 17, color: primaryText),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.blurple.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'ADMIN',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.blurple,
                  fontWeight: FontWeight.w800,
                  fontSize: 10.5,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('admin_refresh_button'),
            tooltip: 'Refresh admin data',
            icon: Icon(Icons.refresh_rounded, size: 20, color: primaryText),
            onPressed: () => appState.refresh(),
          ),
          IconButton(
            key: const Key('admin_theme_button'),
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 20,
              color: primaryText,
            ),
            onPressed: () => appState.toggleDarkMode(),
          ),
          IconButton(
            key: const Key('admin_sign_out_button'),
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded, size: 20, color: AppColors.coral),
            onPressed: () {
              appState.signOut();
              if (widget.onNavigate != null) {
                widget.onNavigate!('/login');
              } else {
                Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
              }
            },
          ),
        ],
      ),
      body: appState.isSyncing &&
              !appState.hasLoadedAnyData &&
              appState.allUsers.isEmpty
          ? const AqentraLoadingStateView(
              label: 'Syncing platform control center…',
            )
          : appState.syncError != null &&
                !appState.hasLoadedAnyData &&
                appState.allUsers.isEmpty
          ? AqentraErrorStateCard(
              title: 'Admin Sync Failed',
              message: appState.syncError!,
              isOffline: appState.isOffline,
              isRetrying: appState.isSyncing,
              onRetry: () => appState.retryConnection(),
            )
          : isModOnly
          ? _buildFlagsTab(appState, isDark, cardBg, borderColor, primaryText, mutedText)
          : IndexedStack(
        index: _navIndex,
        children: [
          _buildHomeBentoTab(
            appState: appState,
            user: user,
            pendingApps: pendingApps,
            pendingReports: pendingReports,
            pendingPayouts: pendingPayouts,
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            primaryText: primaryText,
            mutedText: mutedText,
          ),
          _buildApplicationsTab(appState, isDark, cardBg, borderColor, primaryText, mutedText),
          _buildFlagsTab(appState, isDark, cardBg, borderColor, primaryText, mutedText),
          _buildUsersTab(appState, isDark, canvasColor, cardBg, borderColor, primaryText, mutedText),
          _buildFinanceTab(appState, isDark, canvasColor, cardBg, borderColor, primaryText, mutedText),
        ],
      ),
      bottomNavigationBar: isModOnly
          ? null
          : _buildAdminBottomNav(
        isDark: isDark,
        cardBg: cardBg,
        borderColor: borderColor,
        mutedText: mutedText,
        pendingApps: pendingApps,
        pendingReports: pendingReports,
        pendingPayouts: pendingPayouts,
      ),
    );
  }

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _firstName(String? fullName) {
    final trimmed = (fullName ?? 'Admin').trim();
    if (trimmed.isEmpty) return 'Admin';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  Widget _buildHomeBentoTab({
    required AppState appState,
    required Person user,
    required int pendingApps,
    required int pendingReports,
    required int pendingPayouts,
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    final totalUrgent = pendingApps + pendingReports + pendingPayouts;
    final pendingApplications = appState.tutorApplications
        .where((a) => a.status == 'pending')
        .toList();

    return RefreshIndicator(
      onRefresh: () => appState.refresh(),
      color: AppColors.blurple,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          // 1. Editorial Greeting + Urgent Status Pill (HomeScreen DNA)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_timeGreeting()}, ${_firstName(user.displayName)}',
                      style: AppTypography.displayMedium.copyWith(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                        letterSpacing: -0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'UM · Platform Administration',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 13,
                        color: mutedText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: totalUrgent > 0
                      ? (isDark ? AppColors.coral.withValues(alpha: 0.16) : AppColors.coralLight)
                      : (isDark ? AppColors.emerald.withValues(alpha: 0.16) : AppColors.emeraldLight),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (totalUrgent > 0 ? AppColors.coral : AppColors.emerald)
                        .withValues(alpha: isDark ? 0.35 : 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      totalUrgent > 0 ? Icons.notifications_active_rounded : Icons.verified_rounded,
                      size: 15,
                      color: totalUrgent > 0 ? AppColors.coral : AppColors.emerald,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      totalUrgent > 0 ? '$totalUrgent Urgent' : 'All Clear',
                      style: AppTypography.labelMedium.copyWith(
                        color: totalUrgent > 0 ? AppColors.coral : AppColors.emerald,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 2. 2x2 Bento Grid
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildBentoCard(
                    icon: Icons.verified_user_outlined,
                    iconColor: AppColors.blurple,
                    title: 'Tutor Queue',
                    metric: '$pendingApps',
                    unit: 'waiting',
                    subtitle: pendingApps > 0 ? 'COR & proof ready' : 'All reviewed',
                    subtitleColor: isDark ? AppColors.emerald : AppColors.emeraldDark,
                    cta: 'Verify now →',
                    cardBg: cardBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    onTap: () => setState(() => _navIndex = 1),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildBentoCard(
                    icon: Icons.flag_outlined,
                    iconColor: AppColors.coral,
                    title: 'Content Flags',
                    metric: '$pendingReports',
                    unit: 'open',
                    subtitle: pendingReports > 0 ? 'Needs review' : 'Zero spam',
                    subtitleColor: pendingReports > 0
                        ? AppColors.coral
                        : (isDark ? AppColors.emerald : AppColors.emeraldDark),
                    cta: 'Moderate →',
                    cardBg: cardBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    onTap: () => setState(() => _navIndex = 2),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildBentoCard(
                    icon: Icons.account_balance_wallet_outlined,
                    iconColor: AppColors.emerald,
                    title: 'Escrow & Fees',
                    metric: '₱${appState.totalPlatformFeesCollected.toStringAsFixed(0)}',
                    unit: '${appState.platformFeePercent.toStringAsFixed(0)}% fee',
                    subtitle: pendingPayouts > 0 ? '$pendingPayouts payout(s) pending' : 'No pending payouts',
                    subtitleColor: pendingPayouts > 0
                        ? (isDark ? AppColors.amber : AppColors.amberDark)
                        : mutedText,
                    cta: 'Open ledger →',
                    cardBg: cardBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    onTap: () => setState(() => _navIndex = 4),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildBentoCard(
                    icon: Icons.people_outline_rounded,
                    iconColor: AppColors.amber,
                    title: 'UM Directory',
                    metric: '${appState.allUsers.length}',
                    unit: 'accounts',
                    subtitle: '${appState.tutors.length} active tutors',
                    subtitleColor: mutedText,
                    cta: 'Inspect users →',
                    cardBg: cardBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    onTap: () => setState(() => _navIndex = 3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Priority Triage Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PRIORITY TRIAGE',
                style: AppTypography.labelMedium.copyWith(
                  color: mutedText,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _navIndex = 1),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'See all →',
                  style: TextStyle(
                    color: AppColors.blurple,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (pendingApplications.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.emerald.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.check_circle_outline_rounded, color: AppColors.emerald),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tutor queue is clear',
                          style: AppTypography.titleMedium.copyWith(fontSize: 14, color: primaryText),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'All pending tutor applications have been reviewed.',
                          style: AppTypography.bodySmall.copyWith(color: mutedText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            ...pendingApplications.map(
              (app) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildApplicationCard(
                  app: app,
                  appState: appState,
                  cardBg: cardBg,
                  borderColor: borderColor,
                  primaryText: primaryText,
                  mutedText: mutedText,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBentoCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String metric,
    required String unit,
    required String subtitle,
    required Color subtitleColor,
    required String cta,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
    required VoidCallback onTap,
  }) {
    return Material(
      color: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 15, color: iconColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          title,
                          style: AppTypography.labelMedium.copyWith(
                            color: mutedText,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        metric,
                        style: AppTypography.displayMedium.copyWith(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: primaryText,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          unit,
                          style: AppTypography.bodySmall.copyWith(fontSize: 11.5, color: mutedText),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: subtitleColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                cta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.blurple,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdminBottomNav({
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color mutedText,
    required int pendingApps,
    required int pendingReports,
    required int pendingPayouts,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        border: Border(
          top: BorderSide(color: borderColor.withValues(alpha: 0.8), width: 1),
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
                child: _buildAdminNavItem(
                  index: 0,
                  label: 'Home',
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard_rounded,
                  mutedText: mutedText,
                ),
              ),
              Expanded(
                child: _buildAdminNavItem(
                  index: 1,
                  label: 'Applications',
                  icon: Icons.verified_user_outlined,
                  activeIcon: Icons.verified_user_rounded,
                  badgeCount: pendingApps,
                  mutedText: mutedText,
                ),
              ),
              Expanded(
                child: _buildAdminNavItem(
                  index: 2,
                  label: 'Flags',
                  icon: Icons.flag_outlined,
                  activeIcon: Icons.flag_rounded,
                  badgeCount: pendingReports,
                  mutedText: mutedText,
                ),
              ),
              Expanded(
                child: _buildAdminNavItem(
                  index: 3,
                  label: 'Users',
                  icon: Icons.people_outline_rounded,
                  activeIcon: Icons.people_rounded,
                  mutedText: mutedText,
                ),
              ),
              Expanded(
                child: _buildAdminNavItem(
                  index: 4,
                  label: 'Finance',
                  icon: Icons.account_balance_wallet_outlined,
                  activeIcon: Icons.account_balance_wallet_rounded,
                  badgeCount: pendingPayouts,
                  mutedText: mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdminNavItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
    required Color mutedText,
    int badgeCount = 0,
  }) {
    final isSelected = _navIndex == index;
    final color = isSelected ? AppColors.blurple : mutedText;

    return InkWell(
      onTap: () => setState(() => _navIndex = index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.blurple.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(isSelected ? activeIcon : icon, size: 21, color: color),
                if (badgeCount > 0)
                  Positioned(
                    right: -7,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.coral,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 403 Screen
  Widget _buildForbiddenScreen({
    required Color canvasColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    return Scaffold(
      backgroundColor: canvasColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: AppColors.coralLight,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.coral.withValues(alpha: 0.3), width: 3),
                ),
                child: const Center(
                  child: Icon(Icons.gpp_bad_rounded, color: AppColors.coral, size: 48),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Access Denied (403)',
                style: AppTypography.displayMedium.copyWith(fontSize: 24, fontWeight: FontWeight.bold, color: primaryText),
              ),
              const SizedBox(height: 12),
              Text(
                'This area is restricted to Aqentra platform administrators.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(color: mutedText, height: 1.4),
              ),
              const SizedBox(height: 32),
              AqentraButton(
                key: const Key('forbidden_feed_button'),
                label: 'Return to Feed',
                variant: ButtonVariant.primary,
                isFullWidth: true,
                isTactile: true,
                onPressed: () => _navigateTo('/feed'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showProofDialog(BuildContext context, String userName, String proofUrl) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Widget preview;
    if (proofUrl.startsWith('data:image/') && proofUrl.contains(',')) {
      try {
        final bytes = base64Decode(proofUrl.split(',').last);
        preview = ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(bytes, fit: BoxFit.contain, height: 240),
        );
      } catch (_) {
        preview = const Text('Unable to render image proof.');
      }
    } else if (proofUrl.startsWith('data:application/pdf')) {
      preview = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.picture_as_pdf_rounded, size: 52, color: AppColors.coral),
          const SizedBox(height: 8),
          Text('PDF credential uploaded by $userName', textAlign: TextAlign.center),
        ],
      );
    } else {
      preview = SelectableText(
        proofUrl,
        style: AppTypography.bodySmall.copyWith(color: AppColors.blurple),
      );
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkCardBg : AppColors.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Proof — $userName', style: AppTypography.titleMedium),
        content: preview,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // Applications Tab
  Widget _buildApplicationsTab(
    AppState appState,
    bool isDark,
    Color cardBg,
    Color borderColor,
    Color primaryText,
    Color mutedText,
  ) {
    final apps = appState.tutorApplications;

    if (apps.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_turned_in_rounded, size: 56, color: mutedText.withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            Text('No tutor applications', style: AppTypography.titleMedium.copyWith(color: mutedText)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: apps.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildApplicationCard(
        app: apps[index],
        appState: appState,
        cardBg: cardBg,
        borderColor: borderColor,
        primaryText: primaryText,
        mutedText: mutedText,
      ),
    );
  }

  Widget _buildApplicationCard({
    required TutorApplication app,
    required AppState appState,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    final isPending = app.status == 'pending';

    return Container(
      key: Key('app_card_${app.id}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor.withValues(alpha: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    AqentraAvatar(name: app.userName, radius: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(app.userName, style: AppTypography.titleMedium.copyWith(fontSize: 15, color: primaryText)),
                          if (app.userEmail != null)
                            Text(app.userEmail!, style: AppTypography.bodySmall.copyWith(color: mutedText)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              StatusPill(
                label: app.status.toUpperCase(),
                color: app.status == 'approved'
                    ? AppColors.emerald
                    : (app.status == 'rejected' ? AppColors.coral : AppColors.amberDark),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: app.subjects.map((s) => SubjectPill(subject: s, showPrefixHash: true)).toList(),
          ),
          const SizedBox(height: 10),
          Text(
            app.experience,
            style: AppTypography.bodyMedium.copyWith(fontSize: 13, height: 1.35, color: primaryText),
          ),
          if (app.proofUrl != null && app.proofUrl!.isNotEmpty) ...[
            const SizedBox(height: 10),
            InkWell(
              key: Key('view_proof_${app.id}'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => _showProofDialog(context, app.userName, app.proofUrl!),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.attach_file_rounded, size: 15, color: AppColors.blurple),
                    const SizedBox(width: 4),
                    Text(
                      'View attached proof document',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.blurple,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (isPending) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AqentraButton(
                    key: Key('deny_app_${app.id}'),
                    label: 'Deny',
                    variant: ButtonVariant.danger,
                    isTactile: false,
                    onPressed: () {
                      appState.rejectTutorApplication(app.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Application from ${app.userName} denied.')),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AqentraButton(
                    key: Key('approve_app_${app.id}'),
                    label: 'Approve ✓',
                    variant: ButtonVariant.primary,
                    isTactile: true,
                    onPressed: () {
                      appState.approveTutorApplication(app.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('🎉 ${app.userName} approved as campus tutor!'),
                          backgroundColor: AppColors.emerald,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  ({
    String? title,
    String body,
    String? authorName,
    String? subject,
    List<String> imageUrls,
    bool foundInState,
  }) _resolveReportedTarget(AppState appState, ReportItem report) {
    if (report.targetType == 'question') {
      final matches = appState.questions.where((q) => q.id == report.targetId);
      if (matches.isNotEmpty) {
        final q = matches.first;
        return (
          title: q.title,
          body: q.body,
          authorName: q.authorName,
          subject: q.subject,
          imageUrls: q.imageUrls,
          foundInState: true,
        );
      }
    } else if (report.targetType == 'answer') {
      final matches = appState.answers.where((a) => a.id == report.targetId);
      if (matches.isNotEmpty) {
        final a = matches.first;
        return (
          title: null,
          body: a.body,
          authorName: a.authorName,
          subject: null,
          imageUrls: const [],
          foundInState: true,
        );
      }
    } else if (report.targetType == 'reply') {
      final matches = appState.answerReplies.where((r) => r.id == report.targetId);
      if (matches.isNotEmpty) {
        final r = matches.first;
        return (
          title: null,
          body: r.body,
          authorName: r.authorName,
          subject: null,
          imageUrls: const [],
          foundInState: true,
        );
      }
    }

    final preview = report.targetPreview?.trim() ?? '';
    return (
      title: null,
      body: preview.isNotEmpty
          ? preview
          : 'Content snapshot unavailable or already removed.',
      authorName: null,
      subject: null,
      imageUrls: const [],
      foundInState: preview.isNotEmpty,
    );
  }

  void _showReportedContentDialog(
    BuildContext context,
    AppState appState,
    ReportItem report,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final resolved = _resolveReportedTarget(appState, report);
    final isPending = report.status == 'pending';

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        key: Key('report_review_dialog_${report.id}'),
        backgroundColor: dialogBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.flag_rounded, color: AppColors.coral, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Review Reported ${report.targetType.toUpperCase()}',
                        style: AppTypography.titleMedium.copyWith(
                          color: primaryText,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: mutedText, size: 20),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.coral.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.coral.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reason: ${report.reason}',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.coral,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Reported by ${report.reporterName ?? "Campus Member"}',
                        style: AppTypography.bodySmall.copyWith(color: mutedText, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCanvas : AppColors.canvas,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (resolved.authorName != null || resolved.subject != null) ...[
                        Row(
                          children: [
                            if (resolved.authorName != null)
                              Expanded(
                                child: Text(
                                  'Author: ${resolved.authorName}',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: mutedText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            if (resolved.subject != null)
                              SubjectPill(subject: resolved.subject!, showPrefixHash: true),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (resolved.title != null && resolved.title!.isNotEmpty) ...[
                        Text(
                          resolved.title!,
                          style: AppTypography.titleMedium.copyWith(
                            color: primaryText,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      Text(
                        resolved.body,
                        style: AppTypography.bodyMedium.copyWith(
                          color: primaryText,
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                      if (resolved.imageUrls.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        QuestionImageGallery(
                          imageUrls: resolved.imageUrls,
                          singleImageHeight: 180,
                          multiImageHeight: 120,
                        ),
                      ],
                    ],
                  ),
                ),
                if (isPending) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: AqentraButton(
                          label: 'Clear Flag',
                          variant: ButtonVariant.secondary,
                          isTactile: false,
                          onPressed: () {
                            appState.dismissReport(report.id);
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Flag cleared & report dismissed.')),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AqentraButton(
                          label: 'Warn',
                          variant: ButtonVariant.secondary,
                          isTactile: false,
                          onPressed: () {
                            appState.warnReportedAuthor(report.id);
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Warning sent to author.')),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AqentraButton(
                          label: 'Remove',
                          variant: ButtonVariant.danger,
                          isTactile: true,
                          onPressed: () {
                            appState.removeReportedContent(report.id);
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Reported content removed from campus feed.'),
                                backgroundColor: AppColors.coral,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Flags Tab
  Widget _buildFlagsTab(
    AppState appState,
    bool isDark,
    Color cardBg,
    Color borderColor,
    Color primaryText,
    Color mutedText,
  ) {
    final reports = appState.reports;

    if (reports.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.verified_user_rounded, size: 56, color: AppColors.emerald.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            Text('No flagged content', style: AppTypography.titleMedium.copyWith(color: mutedText)),
            const SizedBox(height: 4),
            Text('The campus feed is clean!', style: AppTypography.bodySmall.copyWith(color: mutedText)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final report = reports[index];
        final isPending = report.status == 'pending';

        return Container(
          key: Key('report_card_${report.id}'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isPending ? AppColors.coral.withValues(alpha: 0.4) : borderColor,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.flag_rounded, color: AppColors.coral, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Report: ${report.targetType.toUpperCase()}',
                        style: AppTypography.titleMedium.copyWith(fontSize: 14, fontWeight: FontWeight.bold, color: primaryText),
                      ),
                    ],
                  ),
                  StatusPill(
                    label: report.status.toUpperCase(),
                    color: report.status == 'removed'
                        ? AppColors.coral
                        : (report.status == 'dismissed' ? AppColors.slate : AppColors.amberDark),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Reason: ${report.reason}',
                style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600, color: primaryText),
              ),
              Builder(
                builder: (context) {
                  final resolved = _resolveReportedTarget(appState, report);
                  final previewText = resolved.title != null && resolved.title!.isNotEmpty
                      ? '${resolved.title}: ${resolved.body}'
                      : resolved.body;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkCanvas : AppColors.slateExtraLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: borderColor.withValues(alpha: 0.6)),
                        ),
                        child: Text(
                          previewText,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            fontStyle: resolved.foundInState ? FontStyle.normal : FontStyle.italic,
                            color: primaryText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        key: Key('review_report_${report.id}'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => _showReportedContentDialog(context, appState, report),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.visibility_outlined, size: 15, color: AppColors.blurple),
                              const SizedBox(width: 5),
                              Text(
                                'Review reported content',
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColors.blurple,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 6),
              Text(
                'Reported by: ${report.reporterName ?? "Campus Member"}',
                style: AppTypography.bodySmall.copyWith(color: mutedText),
              ),
              if (isPending) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: AqentraButton(
                        key: Key('dismiss_report_${report.id}'),
                        label: 'Dismiss',
                        variant: ButtonVariant.secondary,
                        isTactile: false,
                        onPressed: () {
                          appState.dismissReport(report.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Report dismissed.')),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AqentraButton(
                        key: Key('remove_report_${report.id}'),
                        label: 'Remove Content',
                        variant: ButtonVariant.danger,
                        isTactile: true,
                        onPressed: () {
                          appState.removeReportedContent(report.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Reported content removed from campus feed.'),
                              backgroundColor: AppColors.coral,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // Users Tab
  Widget _buildUsersTab(
    AppState appState,
    bool isDark,
    Color canvasColor,
    Color cardBg,
    Color borderColor,
    Color primaryText,
    Color mutedText,
  ) {
    final allUsers = appState.allUsers;

    final filteredUsers = allUsers.where((u) {
      final roleLabel = u.isAdmin ? 'Admin' : (u.isTutor ? 'Tutor' : 'Student');
      final matchesRole = _userRoleFilter == 'All' || roleLabel == _userRoleFilter;
      if (!matchesRole) return false;
      if (_userSearchQuery.isEmpty) return true;
      return u.displayName.toLowerCase().contains(_userSearchQuery.toLowerCase()) ||
          (u.email?.toLowerCase().contains(_userSearchQuery.toLowerCase()) ?? false) ||
          (u.schoolName?.toLowerCase().contains(_userSearchQuery.toLowerCase()) ?? false);
    }).toList();

    return Column(
      children: [
        // User Search Bar & Role Filter
        Container(
          color: cardBg,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            children: [
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCanvas : AppColors.slateExtraLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor.withValues(alpha: 0.6)),
                ),
                child: TextField(
                  onChanged: (val) => setState(() => _userSearchQuery = val.trim()),
                  style: TextStyle(color: primaryText, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search campus members by name or email...',
                    hintStyle: TextStyle(color: mutedText, fontSize: 13.5),
                    prefixIcon: Icon(Icons.search_rounded, size: 20, color: mutedText),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: ['All', 'Admin', 'Tutor', 'Student'].map((role) {
                  final selected = _userRoleFilter == role;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('admin_user_filter_$role'),
                      label: Text(role),
                      selected: selected,
                      onSelected: (_) => setState(() => _userRoleFilter = role),
                      selectedColor: AppColors.blurple,
                      backgroundColor: canvasColor,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : primaryText,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: filteredUsers.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final u = filteredUsers[index];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor.withValues(alpha: 0.8)),
                ),
                child: Row(
                  children: [
                    AqentraAvatar(
                      name: u.displayName,
                      imageUrl: u.avatarUrl,
                      radius: 20,
                      isOnline: u.isOnline,
                      showOnlineDot: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(u.displayName, style: AppTypography.titleMedium.copyWith(fontSize: 14, color: primaryText)),
                              if (u.isVerified) ...[
                                const SizedBox(width: 4),
                                const VerifiedBadge(size: 14),
                              ],
                            ],
                          ),
                          Text(
                            '${u.schoolName ?? "Campus Network"} • ${u.xp} XP',
                            style: AppTypography.bodySmall.copyWith(color: mutedText),
                          ),
                        ],
                      ),
                    ),
                    StatusPill(
                      label: u.isAdmin
                          ? 'Admin'
                          : (u.isModerator ? 'Moderator' : (u.isTutor ? 'Tutor' : 'Student')),
                      color: u.isAdmin
                          ? AppColors.coral
                          : (u.isModerator
                              ? AppColors.amberDark
                              : (u.isTutor ? AppColors.emerald : AppColors.blurple)),
                    ),
                    if (!u.isAdmin) ...[
                      const SizedBox(width: 8),
                      OutlinedButton(
                        key: Key('toggle_mod_btn_${u.id}'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          side: BorderSide(
                            color: u.isModerator ? AppColors.amberDark : borderColor,
                          ),
                        ),
                        onPressed: () => appState.toggleModeratorRole(u.id),
                        child: Text(
                          u.isModerator ? 'Remove Mod' : 'Make Mod',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: u.isModerator ? AppColors.amberDark : primaryText,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // Finance & Commission Tab
  Widget _buildFinanceTab(
    AppState appState,
    bool isDark,
    Color canvasColor,
    Color cardBg,
    Color borderColor,
    Color primaryText,
    Color mutedText,
  ) {
    final pending = appState.pendingWithdrawals;
    final history = appState.transactions
        .where((t) => t.type == 'withdrawal' && t.status != 'pending')
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Revenue & Commission Settings Card
        Container(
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
                  Text(
                    'Platform Revenue & Fee',
                    style: AppTypography.titleMedium.copyWith(fontSize: 15, fontWeight: FontWeight.w800, color: primaryText),
                  ),
                  StatusPill(
                    label: '${appState.platformFeePercent.toStringAsFixed(0)}% Fee',
                    color: AppColors.blurple,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Collected Fees: ₱${appState.totalPlatformFeesCollected.toStringAsFixed(2)}',
                key: const Key('admin_collected_fees_text'),
                style: AppTypography.displayMedium.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('admin_fee_input'),
                      controller: _feeController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: primaryText, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: 'Commission % (0–50)',
                        labelStyle: TextStyle(color: mutedText, fontSize: 13),
                        isDense: true,
                        filled: true,
                        fillColor: canvasColor,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  AqentraButton(
                    key: const Key('admin_save_fee_button'),
                    label: 'Update Fee',
                    variant: ButtonVariant.primary,
                    isTactile: false,
                    onPressed: () {
                      final parsed = double.tryParse(_feeController.text.trim());
                      if (parsed == null || !appState.updatePlatformFeePercent(parsed)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(appState.errorMessage ?? 'Enter a valid fee between 0 and 50%.'),
                            backgroundColor: AppColors.coral,
                          ),
                        );
                        return;
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Platform fee updated to ${appState.platformFeePercent.toStringAsFixed(1)}%.'),
                          backgroundColor: AppColors.emerald,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Pending Tutor Withdrawals (${pending.length})',
                style: AppTypography.titleMedium.copyWith(fontSize: 15, fontWeight: FontWeight.w800, color: primaryText),
              ),
            ),
            if (pending.length > 1)
              TextButton.icon(
                key: const Key('admin_approve_all_withdrawals_button'),
                onPressed: () {
                  final count = appState.approveAllPendingWithdrawals();
                  if (count > 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Approved $count pending tutor payouts.'),
                        backgroundColor: AppColors.emerald,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.done_all_rounded, size: 16, color: AppColors.emerald),
                label: const Text(
                  'Approve All',
                  style: TextStyle(
                    color: AppColors.emerald,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (pending.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              'No pending withdrawal requests.',
              style: AppTypography.bodyMedium.copyWith(color: mutedText),
              textAlign: TextAlign.center,
            ),
          )
        else
          ...pending.map((tx) {
            final anomaly = appState.withdrawalAnomalyReason(tx);
            return Container(
              key: Key('withdrawal_card_${tx.id}'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: anomaly != null
                      ? AppColors.coral.withValues(alpha: 0.65)
                      : borderColor,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          tx.description,
                          style: AppTypography.titleMedium.copyWith(fontSize: 14, color: primaryText),
                        ),
                      ),
                      Text(
                        '₱${tx.amount.toStringAsFixed(2)}',
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.amberDark,
                        ),
                      ),
                    ],
                  ),
                  if (tx.payoutQrUrl != null && tx.payoutQrUrl!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Payout QR Code (Tap to zoom & scan)',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    QuestionImageGallery(
                      imageUrls: [tx.payoutQrUrl!],
                      singleImageHeight: 150,
                    ),
                  ],
                  if (anomaly != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      key: Key('withdrawal_anomaly_${tx.id}'),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.coral.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.coral),
                          const SizedBox(width: 6),
                          Text(
                            'Anomaly: $anomaly',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.coral,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AqentraButton(
                          key: Key('reject_withdrawal_${tx.id}'),
                          label: 'Reject & Refund',
                          variant: ButtonVariant.danger,
                          isTactile: false,
                          onPressed: () => appState.rejectWithdrawal(tx.id),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AqentraButton(
                          key: Key('approve_withdrawal_${tx.id}'),
                          label: 'Approve Payout',
                          variant: ButtonVariant.primary,
                          isTactile: true,
                          onPressed: () => appState.approveWithdrawal(tx.id),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),

        if (history.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Processed Withdrawals',
            style: AppTypography.titleMedium.copyWith(fontSize: 14, color: mutedText),
          ),
          const SizedBox(height: 8),
          ...history.map((tx) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(tx.description, style: AppTypography.bodySmall.copyWith(color: primaryText)),
                    ),
                    StatusPill(
                      label: '${tx.status.toUpperCase()} · ₱${tx.amount.toStringAsFixed(0)}',
                      color: tx.status == 'completed' ? AppColors.emerald : AppColors.coral,
                    ),
                  ],
                ),
              )),
        ],
      ],
    );
  }
}
