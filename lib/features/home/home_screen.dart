import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_app_bar.dart';
import '../../core/widgets/aqentra_avatar.dart';
import '../../core/widgets/aqentra_bottom_nav.dart';
import '../../core/widgets/network_status_widgets.dart';
import '../../core/widgets/verified_badge.dart';
import '../../models/tutoring_model.dart';
import '../../state/app_state.dart';
import '../feed/widgets/question_card.dart';
import 'widgets/campus_shop_sheet.dart';
import 'widgets/top_up_dialog.dart';

class HomeScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const HomeScreen({super.key, this.onNavigate});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final appState = AqentraScope.of(context);
      if (appState.questions.isEmpty || appState.tutors.isEmpty) {
        appState.syncWithSupabase();
      }
    });
  }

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

  Future<void> _handleRefresh() async {
    final appState = AqentraScope.of(context);
    await appState.syncWithSupabase();
  }

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _firstName(String? fullName) {
    final trimmed = (fullName ?? 'Student').trim();
    if (trimmed.isEmpty) return 'Student';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String _formatSessionTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = target.difference(today).inDays;

    String dayLabel;
    if (diffDays == 0) {
      dayLabel = 'Today';
    } else if (diffDays == 1) {
      dayLabel = 'Tomorrow';
    } else {
      const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      dayLabel = '${weekdays[dt.weekday - 1]}, ${months[dt.month - 1]} ${dt.day}';
    }

    final hour12 = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$dayLabel · $hour12:$minute $period';
  }

  TutoringSession? _nextSession(List<TutoringSession> sessions) {
    final active = sessions
        .where((s) => s.status == 'accepted' || s.status == 'pending')
        .toList();
    if (active.isEmpty) return null;
    active.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return active.first;
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final user = appState.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final cardBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;

    final streak = user?.streak ?? 0;
    final hasFreeze = appState.userInventory.contains('item_streak_freeze');

    final upcomingSession = _nextSession(appState.userSessions);
    final activeSessionsCount = appState.userSessions
        .where((s) => s.status == 'accepted' || s.status == 'pending')
        .length;
    final unansweredCount =
        appState.questions.where((q) => q.answerCount == 0).length;
    final isTutor = user?.isTutor ?? false;

    final sortedTutors = [...appState.tutors]
      ..sort((a, b) {
        if (a.isOnline != b.isOnline) return a.isOnline ? -1 : 1;
        return b.rating.compareTo(a.rating);
      });

    final featuredQuestion = appState.questions.isEmpty
        ? null
        : appState.questions.firstWhere(
            (q) => q.answerCount == 0,
            orElse: () => appState.questions.first,
          );

    return Scaffold(
      backgroundColor: canvasColor,
      appBar: AqentraAppBar(
        showLogo: true,
        showSearch: false,
        automaticallyImplyLeading: false,
        coins: appState.coinsBalance,
        onCoinsTap: () => TopUpDialog.show(context),
        onShopTap: () => CampusShopSheet.show(context),
        unreadNotifications: appState.unreadNotificationCount,
        avatarUrl: user?.avatarUrl,
        userName: user?.displayName ?? 'Campus Student',
        onNotificationTap: () => _navigateTo('/notifications'),
        onAvatarTap: () => _navigateTo('/me'),
      ),
      body: appState.isSyncing && !appState.hasLoadedAnyData
          ? const AqentraLoadingStateView(
              label: 'Syncing your campus dashboard…',
            )
          : appState.syncError != null && !appState.hasLoadedAnyData
          ? AqentraErrorStateCard(
              title: 'Unable to Load Dashboard',
              message: appState.syncError!,
              isOffline: appState.isOffline,
              isRetrying: appState.isSyncing,
              onRetry: () => appState.retryConnection(),
            )
          : RefreshIndicator(
        onRefresh: _handleRefresh,
        color: AppColors.blurple,
        child: CustomScrollView(
          slivers: [
            if (appState.pendingLevelUp != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          appState.pendingLevelUp!.rankColor.withValues(alpha: isDark ? 0.28 : 0.16),
                          AppColors.blurple.withValues(alpha: isDark ? 0.22 : 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: appState.pendingLevelUp!.rankColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          appState.pendingLevelUp!.rankEmoji,
                          style: const TextStyle(fontSize: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Level Up! Level ${appState.pendingLevelUp!.level}',
                                style: AppTypography.titleMedium.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: primaryText,
                                ),
                              ),
                              Text(
                                'New Rank Unlocked: ${appState.pendingLevelUp!.rankTitle}',
                                style: AppTypography.bodySmall.copyWith(
                                  color: mutedText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close_rounded, size: 18, color: mutedText),
                          onPressed: () => appState.clearPendingLevelUp(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            // 1. Editorial Greeting & Streak Pill
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_timeGreeting()}, ${_firstName(user?.displayName)}',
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
                            user?.schoolName ?? 'UM · College of Computing Education',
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
                    InkWell(
                      key: const Key('home_streak_pill'),
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              hasFreeze
                                  ? '$streak-day study streak active (Streak Freeze equipped).'
                                  : '$streak-day study streak. Keep answering or studying daily.',
                            ),
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.coral.withValues(alpha: 0.16)
                              : AppColors.coralLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.coral.withValues(alpha: isDark ? 0.35 : 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_fire_department_rounded,
                              size: 16,
                              color: AppColors.coral,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${streak}d',
                              style: AppTypography.labelMedium.copyWith(
                                color: AppColors.coral,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 2. Option D Bento Row: Unanswered Q&A + My Week
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Left Card: Unanswered Q&A
                      Expanded(
                        child: Material(
                          color: cardBg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: borderColor),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: const Key('home_unanswered_qa_card'),
                            onTap: () => _navigateTo('/feed'),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.help_outline_rounded,
                                            size: 16,
                                            color: AppColors.blurple,
                                          ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              'Unanswered Q&A',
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
                                      const SizedBox(height: 8),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            '$unansweredCount',
                                            style: AppTypography.displayMedium.copyWith(
                                              fontSize: 24,
                                              fontWeight: FontWeight.w800,
                                              color: primaryText,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              unansweredCount == 1 ? 'open' : 'open',
                                              style: AppTypography.bodySmall.copyWith(
                                                fontSize: 12,
                                                color: mutedText,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '+30 XP per answer',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: isDark ? AppColors.emerald : AppColors.emeraldDark,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'Answer now →',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.blurple,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Right Card: My Week
                      Expanded(
                        child: Material(
                          color: cardBg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: borderColor),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: const Key('home_my_week_card'),
                            onTap: () => _navigateTo(
                              activeSessionsCount > 0 ? '/messages' : '/tutoring',
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.calendar_today_rounded,
                                            size: 15,
                                            color: AppColors.emerald,
                                          ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              'My Week',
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
                                      const SizedBox(height: 8),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            '$activeSessionsCount',
                                            style: AppTypography.displayMedium.copyWith(
                                              fontSize: 24,
                                              fontWeight: FontWeight.w800,
                                              color: primaryText,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              activeSessionsCount == 1 ? 'session' : 'sessions',
                                              style: AppTypography.bodySmall.copyWith(
                                                fontSize: 12,
                                                color: mutedText,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        isTutor
                                            ? 'Avail: ${user?.availableWindow ?? '2–6 PM'}'
                                            : (upcomingSession != null
                                                ? 'Next: ${_formatSessionTime(upcomingSession.scheduledAt)}'
                                                : 'Book a UM peer tutor'),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: isTutor ? FontWeight.w700 : FontWeight.w500,
                                          color: isTutor
                                              ? (isDark ? AppColors.emerald : AppColors.emeraldDark)
                                              : mutedText,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'View schedule →',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.blurple,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 4. Up Next Session (or New-Account Onboarding Card)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
                child: _buildSectionHeader(
                  title: 'Up next',
                  actionLabel: upcomingSession != null ? 'All chats' : 'Find a tutor',
                  onActionTap: () => _navigateTo(
                    upcomingSession != null ? '/messages' : '/tutoring',
                  ),
                  primaryText: primaryText,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: upcomingSession != null
                    ? _buildUpcomingSessionCard(
                        session: upcomingSession,
                        isStudent: appState.currentUserId == upcomingSession.studentId,
                        cardBg: cardBg,
                        borderColor: borderColor,
                        primaryText: primaryText,
                        mutedText: mutedText,
                        isDark: isDark,
                      )
                    : _buildEmptySectionCard(
                        key: const Key('home_empty_session_card'),
                        icon: Icons.school_rounded,
                        iconColor: AppColors.blurple,
                        title: 'No upcoming tutoring sessions',
                        subtitle: 'Book a verified UM peer tutor for 1-on-1 help on any course.',
                        actionLabel: 'Browse tutors →',
                        onTap: () => _navigateTo('/tutoring'),
                        cardBg: cardBg,
                        borderColor: borderColor,
                        primaryText: primaryText,
                        mutedText: mutedText,
                        isDark: isDark,
                      ),
              ),
            ),

            // 5. Peer Tutors Carousel (or Empty Card)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
                child: _buildSectionHeader(
                  title: 'Peer tutors',
                  actionLabel: 'Directory',
                  onActionTap: () => _navigateTo('/tutoring'),
                  primaryText: primaryText,
                ),
              ),
            ),
            if (sortedTutors.isNotEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 142,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: sortedTutors.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final tutor = sortedTutors[index];
                      return InkWell(
                        key: Key('home_tutor_card_${tutor.id}'),
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _navigateTo('/profile/${tutor.id}'),
                        child: Container(
                          width: 160,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AqentraAvatar(
                                    imageUrl: tutor.avatarUrl,
                                    name: tutor.displayName,
                                    radius: 19,
                                    showOnlineDot: true,
                                    isOnline: tutor.isOnline,
                                    equippedCosmetic: tutor.equippedCosmetic,
                                  ),
                                  const Spacer(),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.star_rounded,
                                        size: 14,
                                        color: isDark ? AppColors.amber : AppColors.amberDark,
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        tutor.rating.toStringAsFixed(1),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: primaryText,
                                          fontFeatures: const [FontFeature.tabularFigures()],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      tutor.displayName,
                                      style: AppTypography.titleMedium.copyWith(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: primaryText,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (tutor.isVerified) ...[
                                    const SizedBox(width: 4),
                                    const VerifiedBadge(size: 13),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tutor.subjects.isNotEmpty
                                    ? tutor.subjects.first
                                    : 'General Studies',
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 12,
                                  color: mutedText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const Spacer(),
                              Text(
                                tutor.isFreeVolunteer
                                    ? 'Free volunteer'
                                    : '${tutor.hourlyRate.toInt()} coins/hr',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: tutor.isFreeVolunteer
                                      ? AppColors.emerald
                                      : AppColors.blurple,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildEmptySectionCard(
                    key: const Key('home_empty_tutors_card'),
                    icon: Icons.verified_rounded,
                    iconColor: AppColors.emerald,
                    title: 'Peer tutors available on campus',
                    subtitle: 'Explore verified tutors or apply to share your subject mastery.',
                    actionLabel: isTutor ? 'Open Tutor Desk →' : 'Apply as a Tutor →',
                    onTap: () => _navigateTo(isTutor ? '/tutoring' : '/verify-tutor'),
                    cardBg: cardBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    isDark: isDark,
                  ),
                ),
              ),

            // 6. Featured Question (or Ask First Question Card)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 4),
                child: _buildSectionHeader(
                  title: featuredQuestion == null
                      ? 'Campus Q&A'
                      : (featuredQuestion.answerCount == 0
                          ? 'Needs an answer'
                          : 'Recent in feed'),
                  actionLabel: 'Browse feed',
                  onActionTap: () => _navigateTo('/feed'),
                  primaryText: primaryText,
                ),
              ),
            ),
            if (featuredQuestion != null)
              SliverToBoxAdapter(
                child: QuestionCard(
                  question: featuredQuestion,
                  onTap: () => _navigateTo('/question/${featuredQuestion.id}'),
                  onLike: () => appState.toggleLikeQuestion(featuredQuestion.id),
                ),
              )
            else
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildEmptySectionCard(
                    key: const Key('home_empty_question_card'),
                    icon: Icons.forum_outlined,
                    iconColor: AppColors.amberDark,
                    title: 'Ask your first coursework question',
                    subtitle: 'Stuck on an assignment? Post to your UM peers and earn +15 XP.',
                    actionLabel: 'Ask a question →',
                    onTap: () => _navigateTo('/ask'),
                    cardBg: cardBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    isDark: isDark,
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
      bottomNavigationBar: AqentraBottomNav(
        currentIndex: 0,
        onTap: _onBottomNavTapped,
        unreadNotifications: appState.unreadNotificationCount,
        unreadChats: appState.unreadChatCount,
        onAskTap: () => _navigateTo('/ask'),
      ),
    );
  }

  Widget _buildEmptySectionCard({
    Key? key,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onTap,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
    required bool isDark,
  }) {
    return Material(
      key: key,
      color: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 12,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      actionLabel,
                      style: const TextStyle(
                        color: AppColors.blurple,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onActionTap,
    required Color primaryText,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTypography.titleMedium.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: primaryText,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onActionTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text(
              actionLabel,
              style: const TextStyle(
                color: AppColors.blurple,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUpcomingSessionCard({
    required TutoringSession session,
    required bool isStudent,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
    required bool isDark,
  }) {
    final peerName = isStudent
        ? (session.tutorName ?? 'Peer Tutor')
        : (session.studentName ?? 'Student');
    final peerAvatar = isStudent ? session.tutorAvatar : session.studentAvatar;
    final isAccepted = session.status == 'accepted';
    final statusColor = isAccepted ? AppColors.emerald : AppColors.amber;
    final statusLabel = isAccepted ? 'Confirmed' : 'Pending';

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _navigateTo('/chat/${session.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 14, color: AppColors.blurple),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _formatSessionTime(session.scheduledAt),
                      style: const TextStyle(
                        color: AppColors.blurple,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: isAccepted
                            ? (isDark ? AppColors.emerald : AppColors.emeraldDark)
                            : (isDark ? AppColors.amber : AppColors.amberDark),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                session.subject,
                style: AppTypography.titleMedium.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                session.description,
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 13,
                  color: mutedText,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 10),
              Row(
                children: [
                  AqentraAvatar(
                    imageUrl: peerAvatar,
                    name: peerName,
                    radius: 13,
                    equippedCosmetic: AqentraScope.of(context).cosmeticForUser(
                      isStudent ? session.tutorId : session.studentId,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$peerName · ${session.durationMinutes} min',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 12,
                        color: mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Text(
                    'Open chat',
                    style: TextStyle(
                      color: AppColors.blurple,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: AppColors.blurple,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
