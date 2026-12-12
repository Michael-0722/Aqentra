import 'package:flutter/material.dart';
import '../../core/constants/academic_catalog.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_app_bar.dart';
import '../../core/widgets/aqentra_bottom_nav.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/aqentra_confirm_dialog.dart';
import '../../core/widgets/network_status_widgets.dart';
import '../../core/widgets/report_modal.dart';
import '../../core/widgets/searchable_subject_picker.dart';
import '../../core/widgets/subject_pill.dart';
import '../../state/app_state.dart';
import '../home/widgets/campus_shop_sheet.dart';
import '../home/widgets/top_up_dialog.dart';
import 'widgets/question_card.dart';

class FeedScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const FeedScreen({super.key, this.onNavigate});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  String _selectedSubject = 'All';
  String _selectedLevel = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
        _navigateTo('/home');
        break;
      case 1:
        // already on feed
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
    await appState.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final user = appState.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final cardColor = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryTextColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedTextColor = isDark ? AppColors.darkTextMuted : AppColors.slate;

    // Filter questions
    final filteredQuestions = appState.questions.where((q) {
      final matchesSubject = _selectedSubject == 'All' || q.subject == _selectedSubject;
      final matchesLevel = _selectedLevel == 'All' || q.academicLevel == _selectedLevel;
      final matchesQuery = _searchQuery.isEmpty ||
          q.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          q.body.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesSubject && matchesLevel && matchesQuery;
    }).toList();

    filteredQuestions.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return 0;
    });

    return Scaffold(
      backgroundColor: canvasColor,
      appBar: AqentraAppBar(
        title: 'Campus Feed',
        showLogo: false,
        showMascotPrefix: false,
        coins: appState.coinsBalance,
        onCoinsTap: () => TopUpDialog.show(context),
        onShopTap: () => CampusShopSheet.show(context),
        showSearch: false,
        automaticallyImplyLeading: false,
        unreadNotifications: appState.unreadNotificationCount,
        avatarUrl: user?.avatarUrl,
        userName: user?.displayName ?? 'Campus Student',
        onNotificationTap: () => _navigateTo('/notifications'),
        onAvatarTap: () => _navigateTo('/me'),
      ),
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: AppColors.blurple,
        child: CustomScrollView(
          slivers: [
            // Search Bar & Filter Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search Field
                    TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val.trim()),
                      style: TextStyle(color: primaryTextColor, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Search campus questions…',
                        hintStyle: TextStyle(color: mutedTextColor, fontSize: 14),
                        prefixIcon: Icon(Icons.search_rounded, color: mutedTextColor, size: 20),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: Icon(Icons.close_rounded, size: 18, color: mutedTextColor),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        fillColor: cardColor,
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: borderColor, width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: borderColor, width: 1),
                        ),
                        focusedBorder: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          borderSide: BorderSide(color: AppColors.blurple, width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Subject Filter Bar
                    SizedBox(
                      height: 36,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                          SubjectPill(
                            subject: 'All',
                            isSelected: _selectedSubject == 'All',
                            showPrefixHash: false,
                            onTap: () => setState(() => _selectedSubject = 'All'),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            key: const Key('feed_subject_browse_btn'),
                            onTap: () async {
                              final customFromQuestions = appState.questions.map((q) => q.subject);
                              final picked = await SubjectPickerSheet.show(
                                context,
                                title: 'Filter by Subject',
                                subtitle: 'Search all UM subjects or custom question topics',
                                selectedSubject: _selectedSubject,
                                extraCustomSubjects: [
                                  ...customFromQuestions,
                                  ...?user?.subjects,
                                ],
                                includeAllOption: true,
                                allowCustomAdd: false,
                              );
                              if (picked != null && mounted) {
                                setState(() => _selectedSubject = picked);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.darkCardBg : AppColors.cardBg,
                                borderRadius: BorderRadius.circular(AppColors.pillRadius),
                                border: Border.all(color: borderColor, width: 1.3),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.tune_rounded, size: 14, color: primaryTextColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Browse',
                                    style: AppTypography.labelPill.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: primaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_selectedSubject != 'All' &&
                              !AcademicCatalog.isPresetSubject(_selectedSubject))
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: SubjectPill(
                                subject: _selectedSubject,
                                isSelected: true,
                                showPrefixHash: true,
                                onTap: () => setState(() => _selectedSubject = 'All'),
                              ),
                            ),
                          ...AcademicCatalog.mergeWithCustomSubjects([
                            ...appState.questions.map((q) => q.subject),
                            ...?user?.subjects,
                          ]).where((s) => s == _selectedSubject ? AcademicCatalog.isPresetSubject(s) : true).map((subj) {
                            final isSel = _selectedSubject == subj;
                            final emoji = AcademicCatalog.subjectIcons[subj];
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: SubjectPill(
                                subject: subj,
                                isSelected: isSel,
                                showPrefixHash: true,
                                emoji: emoji,
                                onTap: () => setState(() => _selectedSubject = subj),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    ),
                    const SizedBox(height: 8),

                    // Level Filter Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Text('Level: ', style: AppTypography.bodySmall.copyWith(color: mutedTextColor)),
                          const SizedBox(width: 6),
                          ...['All', ...AcademicCatalog.academicLevels].map((level) {
                            final isSel = _selectedLevel == level;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedLevel = level),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isSel ? AppColors.blurple : cardColor,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSel ? AppColors.blurple : borderColor,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    level,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                                      color: isSel ? Colors.white : primaryTextColor,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Questions List, Loading, Error, or Empty State
            if (appState.isSyncing && appState.questions.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: AqentraLoadingStateView(
                  label: 'Loading campus feed…',
                ),
              )
            else if (appState.syncError != null && appState.questions.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: AqentraErrorStateCard(
                  title: 'Unable to Load Feed',
                  message: appState.syncError!,
                  isOffline: appState.isOffline,
                  isRetrying: appState.isSyncing,
                  onRetry: () => appState.retryConnection(),
                ),
              )
            else if (filteredQuestions.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.blurple.withValues(alpha: 0.2) : AppColors.blurpleLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.forum_outlined, size: 44, color: AppColors.blurple),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No questions found',
                          style: AppTypography.titleLarge.copyWith(fontSize: 18, color: primaryTextColor),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Be the first to ask a question in this topic!',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(color: mutedTextColor),
                        ),
                        const SizedBox(height: 20),
                        AqentraButton(
                          label: 'Ask the First Question (+15 XP)',
                          icon: Icons.add_rounded,
                          variant: ButtonVariant.primary,
                          onPressed: () => _navigateTo('/ask'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final q = filteredQuestions[index];
                    return QuestionCard(
                      question: q,
                      onTap: () => _navigateTo('/question/${q.id}'),
                      onLike: () => appState.toggleLikeQuestion(q.id),
                      onReport: () => showReportModal(
                        context,
                        targetType: 'question',
                        targetId: q.id,
                        targetPreview: '${q.title}: ${q.body}',
                      ),
                      onDelete: (q.authorId == appState.currentUserId)
                          ? () async {
                              final confirm = await showAqentraConfirmDialog(
                                context: context,
                                title: 'Delete Question?',
                                message: 'Are you sure you want to delete this question? All answers and replies will also be permanently removed.',
                                confirmLabel: 'Delete',
                                isDestructive: true,
                              );
                              if (confirm == true) {
                                appState.deleteQuestion(q.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text(
                                        'Question deleted',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                      backgroundColor: isDark ? AppColors.darkCardBg : AppColors.obsidian,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              }
                            }
                          : null,
                    );
                  },
                  childCount: filteredQuestions.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
      bottomNavigationBar: AqentraBottomNav(
        currentIndex: 1,
        unreadNotifications: appState.unreadNotificationCount,
        unreadChats: appState.unreadChatCount,
        onTap: _onBottomNavTapped,
        onAskTap: () => _navigateTo('/ask'),
      ),
    );
  }
}
