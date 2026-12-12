import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_avatar.dart';
import '../../core/widgets/aqentra_bottom_sheet.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/scholar_level_pill.dart';
import '../../core/widgets/star_rating_row.dart';
import '../../core/widgets/status_pill.dart';
import '../../core/widgets/subject_pill.dart';
import '../../core/widgets/verified_badge.dart';
import '../../models/answer_model.dart';
import '../../models/person_model.dart';
import '../../models/tutoring_model.dart';
import '../../state/app_state.dart';
import '../feed/widgets/question_card.dart';
import '../tutoring/tutoring_directory_screen.dart';

class PublicProfileScreen extends StatefulWidget {
  final String userId;
  final void Function(String route)? onNavigate;
  final void Function(Person user)? onRequestTutoring;

  const PublicProfileScreen({
    super.key,
    required this.userId,
    this.onNavigate,
    this.onRequestTutoring,
  });

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  bool _requestedPeerLoad = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_requestedPeerLoad) {
      _requestedPeerLoad = true;
      final appState = AqentraScope.of(context);
      if (appState.currentUserId != widget.userId) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            appState.loadPeerProfile(widget.userId);
          }
        });
      }
    }
  }

  void _navigateTo(String route) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(route);
    } else {
      Navigator.of(context).pushNamed(route);
    }
  }

  void _handleRequest(Person user) {
    if (widget.onRequestTutoring != null) {
      widget.onRequestTutoring!(user);
      return;
    }

    showAqentraBottomSheet(
      context: context,
      title: 'Request Tutoring with ${user.displayName}',
      child: RequestTutoringSheetContent(
        tutor: user,
        onSubmit: (subject, desc, durationMinutes, scheduledAt, isFlexible, paymentMethod) {
          final appState = AqentraScope.of(context);
          final ok = appState.requestTutoring(
            tutorId: user.id,
            subject: subject,
            description: desc,
            scheduledAt: scheduledAt,
            durationMinutes: durationMinutes,
            isFlexibleSchedule: isFlexible,
            paymentMethod: paymentMethod,
          );
          if (!mounted) return false;
          if (ok) {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '🎉 Tutoring request sent to ${user.displayName}!',
                  style: const TextStyle(color: Colors.white),
                ),
                backgroundColor: AppColors.emeraldDark,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return ok;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);

    // Look up person from currentUser, tutors, or cached peer profiles
    final Person person = appState.personForUser(widget.userId) ??
        Person(
          id: widget.userId,
          displayName: 'Campus Peer',
          schoolName: 'Campus Network',
          isTutor: false,
        );

    final userQuestions = appState.questions.where((q) => q.authorId == widget.userId).toList();
    final userAnswers = appState.answers.where((a) => a.authorId == widget.userId).toList();
    final tutorReviews = appState.reviewsForTutor(person.id);
    final showReviewsTab = person.isTutor || tutorReviews.isNotEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final cardColor = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;

    return DefaultTabController(
      length: showReviewsTab ? 3 : 2,
      child: Scaffold(
        backgroundColor: canvasColor,
        appBar: AppBar(
          backgroundColor: cardColor,
          elevation: 0,
          title: Text(
            person.displayName,
            style: AppTypography.titleLarge.copyWith(fontSize: 18, color: primaryText),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: primaryText),
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.of(context).pop();
              } else if (widget.onNavigate != null) {
                widget.onNavigate!('/feed');
              }
            },
          ),
        ),
        body: Column(
          children: [
            // Profile Header Card
            Container(
              padding: const EdgeInsets.all(20),
              color: cardColor,
              child: Column(
                children: [
                  Row(
                    children: [
                      AqentraAvatar(
                        imageUrl: person.avatarUrl,
                        name: person.displayName,
                        radius: 36,
                        showOnlineDot: true,
                        isOnline: person.isOnline,
                        equippedCosmetic: person.equippedCosmetic,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    person.displayName,
                                    style: AppTypography.displayMedium.copyWith(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: primaryText,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (person.isVerified) ...[
                                  const SizedBox(width: 6),
                                  const VerifiedBadge(size: 18),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${person.academicLevel ?? "Student"} • ${person.schoolName ?? "Campus Network"}',
                              style: AppTypography.bodySmall.copyWith(color: mutedText),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                ScholarLevelPill(xp: person.xp),
                                if (person.equippedCosmetic != null)
                                  Builder(
                                    builder: (ctx) {
                                      final cosmetic = appState.shopItems
                                          .where((i) => i.id == person.equippedCosmetic)
                                          .firstOrNull;
                                      if (cosmetic == null) return const SizedBox.shrink();
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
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
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: isDark ? AppColors.amber : AppColors.amberDark,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (person.bio != null && person.bio!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        person.bio!,
                        style: AppTypography.bodyMedium.copyWith(color: primaryText, height: 1.4),
                      ),
                    ),
                  ],
                  if (person.subjects.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: person.subjects.map((subj) {
                          return SubjectPill(subject: subj, showPrefixHash: true);
                        }).toList(),
                      ),
                    ),
                  ],
                  if (person.equippedBadges.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SHOWCASED ACHIEVEMENTS',
                            style: AppTypography.labelMedium.copyWith(
                              fontSize: 10,
                              letterSpacing: 0.6,
                              fontWeight: FontWeight.w800,
                              color: mutedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: person.equippedBadges.map((badgeId) {
                              final ach = appState.achievements
                                  .where((a) => a.id == badgeId)
                                  .firstOrNull;
                              if (ach == null) return const SizedBox.shrink();
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Stats Row
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: canvasColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor, width: 1),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem('⭐ ${person.xp}', 'Campus XP', AppColors.amberDark),
                        Container(width: 1, height: 28, color: borderColor),
                        _buildStatItem('💬 ${userAnswers.length}', 'Answers', AppColors.blurple),
                        Container(width: 1, height: 28, color: borderColor),
                        _buildStatItem('★ ${person.rating.toStringAsFixed(1)}', 'Rating', AppColors.emerald),
                      ],
                    ),
                  ),

                  // Request Tutoring CTA (only for other tutors, never on own profile)
                  if (person.isTutor && person.id != appState.currentUserId) ...[
                    const SizedBox(height: 16),
                    AqentraButton(
                      label: 'Request Tutoring →',
                      variant: ButtonVariant.primary,
                      isFullWidth: true,
                      isTactile: true,
                      onPressed: () => _handleRequest(person),
                    ),
                  ],
                ],
              ),
            ),

            // Tab Bar
            Container(
              color: cardColor,
              child: TabBar(
                labelColor: AppColors.blurple,
                unselectedLabelColor: mutedText,
                indicatorColor: AppColors.blurple,
                indicatorWeight: 3,
                labelStyle: AppTypography.titleMedium.copyWith(fontSize: 13.5),
                tabs: [
                  Tab(text: 'Questions (${userQuestions.length})'),
                  Tab(text: 'Answers (${userAnswers.length})'),
                  if (showReviewsTab) Tab(text: 'Reviews (${tutorReviews.length})'),
                ],
              ),
            ),
            Divider(height: 1, color: borderColor),

            // Tab Views
            Expanded(
              child: TabBarView(
                children: [
                  // Questions Tab
                  _buildQuestionsTab(userQuestions, appState),
                  // Answers Tab
                  _buildAnswersTab(userAnswers, isDark, cardColor, borderColor, primaryText, mutedText),
                  // Verified Tutor Reviews Tab
                  if (showReviewsTab)
                    _buildReviewsTab(
                      person: person,
                      reviews: tutorReviews,
                      isDark: isDark,
                      canvasColor: canvasColor,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      primaryText: primaryText,
                      mutedText: mutedText,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String value, String label, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppTypography.titleMedium.copyWith(color: color, fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(fontSize: 11, color: AppColors.slate),
        ),
      ],
    );
  }

  Widget _buildQuestionsTab(List questions, AppState appState) {
    if (questions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No questions posted yet.',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.slate),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: questions.length,
      itemBuilder: (context, index) {
        final q = questions[index];
        return QuestionCard(
          question: q,
          onTap: () => _navigateTo('/question/${q.id}'),
          onLike: () => appState.toggleLikeQuestion(q.id),
        );
      },
    );
  }

  Widget _buildAnswersTab(
    List<Answer> answers,
    bool isDark,
    Color cardColor,
    Color borderColor,
    Color primaryText,
    Color mutedText,
  ) {
    if (answers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No answers submitted yet.',
            style: AppTypography.bodyMedium.copyWith(color: mutedText),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: answers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final a = answers[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (a.isBest) ...[
                const StatusPill(label: 'Best Answer', color: AppColors.emerald),
                const SizedBox(height: 8),
              ],
              Text(
                a.body,
                style: AppTypography.bodyMedium.copyWith(fontSize: 14, color: primaryText),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.thumb_up_alt_outlined, size: 14, color: mutedText),
                  const SizedBox(width: 4),
                  Text('${a.likeCount} likes', style: AppTypography.bodySmall.copyWith(color: mutedText)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReviewsTab({
    required Person person,
    required List<TutoringSession> reviews,
    required bool isDark,
    required Color canvasColor,
    required Color cardColor,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    if (reviews.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No verified student reviews yet.',
            style: AppTypography.bodyMedium.copyWith(color: mutedText),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: reviews.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            key: const Key('public_profile_reviews_summary'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.only(right: 14),
                  decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: borderColor)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        person.rating.toStringAsFixed(2),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: isDark ? AppColors.amber : AppColors.amberDark,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 3),
                      StarRatingRow(rating: person.rating, size: 13),
                      const SizedBox(height: 4),
                      Text(
                        '${reviews.length} review${reviews.length == 1 ? '' : 's'}',
                        style: AppTypography.bodySmall.copyWith(fontSize: 11, color: mutedText),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    children: [5, 4, 3, 2, 1].map((bucket) {
                      final count = reviews.where((r) {
                        final val = r.studentRating ?? 5.0;
                        if (bucket == 5) return val >= 4.5;
                        return val.round() == bucket && val < 4.5;
                      }).length;
                      final ratio = reviews.isEmpty ? 0.0 : count / reviews.length;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24,
                              child: Text(
                                '$bucket★',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: mutedText,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 6,
                                  backgroundColor: canvasColor,
                                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.amber),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 20,
                              child: Text(
                                '$count',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: mutedText,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          );
        }

        final r = reviews[index - 1];
        final score = r.studentRating ?? 5.0;
        return Container(
          key: Key('public_review_card_${r.id}'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      r.studentName ?? 'UM Student',
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StarRatingRow(rating: score, size: 15),
                      const SizedBox(width: 5),
                      Text(
                        score.toStringAsFixed(1),
                        style: TextStyle(
                          color: isDark ? AppColors.amber : AppColors.amberDark,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SubjectPill(subject: r.subject, showPrefixHash: true),
              if (r.reviewComment != null && r.reviewComment!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  r.reviewComment!,
                  style: AppTypography.bodyMedium.copyWith(fontSize: 13.5, color: primaryText),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                '✓ Verified Session',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.emerald : AppColors.emeraldDark,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
