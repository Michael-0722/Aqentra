import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_avatar.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/aqentra_confirm_dialog.dart';
import '../../core/widgets/question_image_gallery.dart';
import '../../core/widgets/report_modal.dart';
import '../../core/widgets/status_pill.dart';
import '../../core/widgets/subject_pill.dart';
import '../../core/widgets/verified_badge.dart';
import '../../core/widgets/xp_reward_overlay.dart';
import '../../models/answer_model.dart';
import '../../models/question_model.dart';
import '../../state/app_state.dart';
import '../profile/public_profile_screen.dart';

enum AnswerFilter {
  mostRelevant,
  newest,
  all,
}

class QuestionDetailScreen extends StatefulWidget {
  final String questionId;
  final void Function(String route)? onNavigate;

  const QuestionDetailScreen({
    super.key,
    required this.questionId,
    this.onNavigate,
  });

  @override
  State<QuestionDetailScreen> createState() => _QuestionDetailScreenState();
}

class _QuestionDetailScreenState extends State<QuestionDetailScreen> {
  final _answerController = TextEditingController();
  String? _answerError;
  final Set<String> _expandedReplyAnswers = {};
  final Set<String> _showAllRepliesAnswers = {};
  static const int _visibleRepliesLimit = 2;
  AnswerFilter _selectedAnswerFilter = AnswerFilter.mostRelevant;
  final Map<String, TextEditingController> _replyControllers = {};
  final Map<String, String?> _replyingToReplyId = {};
  final Map<String, String?> _replyingToAuthorName = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final appState = AqentraScope.of(context);
      appState.incrementQuestionView(widget.questionId);
      appState.loadAnswersForQuestion(widget.questionId);
    });
  }

  @override
  void dispose() {
    _answerController.dispose();
    for (final controller in _replyControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _getReplyController(String answerId) {
    return _replyControllers.putIfAbsent(answerId, () => TextEditingController());
  }

  void _handlePostReply(String answerId) {
    final controller = _getReplyController(answerId);
    final text = controller.text.trim();

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a reply message.'),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final parentReplyId = _replyingToReplyId[answerId];
    final replyingToName = _replyingToAuthorName[answerId];

    final appState = AqentraScope.of(context);
    appState.addAnswerReply(
      answerId: answerId,
      questionId: widget.questionId,
      body: text,
      parentReplyId: parentReplyId,
      replyingToName: replyingToName,
    );

    controller.clear();
    FocusScope.of(context).unfocus();

    setState(() {
      _expandedReplyAnswers.add(answerId);
      _showAllRepliesAnswers.add(answerId);
      _replyingToReplyId[answerId] = null;
      _replyingToAuthorName[answerId] = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('💬 Reply posted! You earned +10 XP.'),
        backgroundColor: AppColors.emerald,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _handlePostAnswer() {
    setState(() => _answerError = null);
    final text = _answerController.text.trim();

    if (text.isEmpty) {
      setState(() => _answerError = 'Please type an answer');
      return;
    } else if (text.length < AppConstants.minBodyLength) {
      setState(() => _answerError = 'Answer must be at least ${AppConstants.minBodyLength} characters');
      return;
    }

    final appState = AqentraScope.of(context);
    appState.addAnswer(
      questionId: widget.questionId,
      body: text,
    );

    _answerController.clear();
    FocusScope.of(context).unfocus();

    XpRewardOverlay.show(
      context,
      xp: 30,
      message: 'Answer Submitted!',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🎉 Answer submitted! +30 XP & +15 Campus Points earned.'),
        backgroundColor: AppColors.emerald,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showEditQuestionDialog(BuildContext context, Question question, AppState appState) {
    final titleController = TextEditingController(text: question.title);
    final bodyController = TextEditingController(text: question.body);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String? titleError;
    String? bodyError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: isDark ? AppColors.darkCardBg : AppColors.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Edit Question',
            style: AppTypography.titleLarge.copyWith(fontSize: 18),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const Key('edit_question_title_field'),
                  controller: titleController,
                  onChanged: (_) {
                    if (titleError != null) setDialogState(() => titleError = null);
                  },
                  decoration: InputDecoration(
                    labelText: 'Title',
                    errorText: titleError,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('edit_question_body_field'),
                  controller: bodyController,
                  maxLines: 4,
                  onChanged: (_) {
                    if (bodyError != null) setDialogState(() => bodyError = null);
                  },
                  decoration: InputDecoration(
                    labelText: 'Description',
                    errorText: bodyError,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const Key('save_edit_question_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.blurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final newTitle = titleController.text.trim();
                final newBody = bodyController.text.trim();
                String? nextTitleErr;
                String? nextBodyErr;

                if (newTitle.isEmpty) {
                  nextTitleErr = 'Please enter a question title';
                } else if (newTitle.length < AppConstants.minTitleLength) {
                  nextTitleErr = 'Title must be at least ${AppConstants.minTitleLength} characters';
                } else if (newTitle.length > AppConstants.maxTitleLength) {
                  nextTitleErr = 'Title cannot exceed ${AppConstants.maxTitleLength} characters';
                }

                if (newBody.isEmpty) {
                  nextBodyErr = 'Please enter a question description';
                } else if (newBody.length < AppConstants.minBodyLength) {
                  nextBodyErr = 'Description must be at least ${AppConstants.minBodyLength} characters';
                } else if (newBody.length > AppConstants.maxBodyLength) {
                  nextBodyErr = 'Description cannot exceed ${AppConstants.maxBodyLength} characters';
                }

                if (nextTitleErr != null || nextBodyErr != null) {
                  setDialogState(() {
                    titleError = nextTitleErr;
                    bodyError = nextBodyErr;
                  });
                  return;
                }

                appState.editQuestion(
                  questionId: question.id,
                  title: newTitle,
                  body: newBody,
                );
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Question updated!'),
                    backgroundColor: AppColors.emerald,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditAnswerDialog(BuildContext context, Answer answer, AppState appState) {
    final bodyController = TextEditingController(text: answer.body);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String? bodyError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: isDark ? AppColors.darkCardBg : AppColors.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Edit Answer',
            style: AppTypography.titleLarge.copyWith(fontSize: 18),
          ),
          content: TextField(
            key: const Key('edit_answer_body_field'),
            controller: bodyController,
            maxLines: 4,
            onChanged: (_) {
              if (bodyError != null) setDialogState(() => bodyError = null);
            },
            decoration: InputDecoration(
              labelText: 'Answer Text',
              errorText: bodyError,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const Key('save_edit_answer_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.blurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final newBody = bodyController.text.trim();
                if (newBody.isEmpty) {
                  setDialogState(() => bodyError = 'Please enter your answer');
                  return;
                }
                if (newBody.length < AppConstants.minBodyLength) {
                  setDialogState(
                    () => bodyError = 'Answer must be at least ${AppConstants.minBodyLength} characters',
                  );
                  return;
                }
                if (newBody.length > AppConstants.maxBodyLength) {
                  setDialogState(
                    () => bodyError = 'Answer cannot exceed ${AppConstants.maxBodyLength} characters',
                  );
                  return;
                }

                appState.editAnswer(
                  answerId: answer.id,
                  body: newBody,
                );
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Answer updated!'),
                    backgroundColor: AppColors.emerald,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditReplyDialog(BuildContext context, AnswerReply reply, AppState appState) {
    final bodyController = TextEditingController(text: reply.body);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String? bodyError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: isDark ? AppColors.darkCardBg : AppColors.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Edit Reply',
            style: AppTypography.titleLarge.copyWith(fontSize: 18),
          ),
          content: TextField(
            key: const Key('edit_reply_body_field'),
            controller: bodyController,
            maxLines: 3,
            onChanged: (_) {
              if (bodyError != null) setDialogState(() => bodyError = null);
            },
            decoration: InputDecoration(
              labelText: 'Reply Text',
              errorText: bodyError,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const Key('save_edit_reply_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.blurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final newBody = bodyController.text.trim();
                if (newBody.isEmpty) {
                  setDialogState(() => bodyError = 'Please enter a reply');
                  return;
                }
                if (newBody.length < 2) {
                  setDialogState(() => bodyError = 'Reply must be at least 2 characters');
                  return;
                }
                if (newBody.length > 500) {
                  setDialogState(() => bodyError = 'Reply cannot exceed 500 characters');
                  return;
                }

                appState.editAnswerReply(
                  replyId: reply.id,
                  body: newBody,
                );
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Reply updated!'),
                    backgroundColor: AppColors.emerald,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final cardBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryTextColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedTextColor = isDark ? AppColors.darkTextMuted : AppColors.slate;

    final questionList = appState.questions.where((q) => q.id == widget.questionId);
    final question = questionList.isNotEmpty ? questionList.first : null;

    if (question == null) {
      return Scaffold(
        backgroundColor: canvasColor,
        appBar: AppBar(
          title: Text('Question Not Found', style: TextStyle(color: primaryTextColor)),
          backgroundColor: cardBg,
          foregroundColor: primaryTextColor,
        ),
        body: Center(
          child: Text(
            'This question has been removed or does not exist.',
            style: TextStyle(color: mutedTextColor),
          ),
        ),
      );
    }

    final rawAnswers = appState.answers.where((a) => a.questionId == widget.questionId).toList();
    List<Answer> answers;
    switch (_selectedAnswerFilter) {
      case AnswerFilter.mostRelevant:
        answers = List<Answer>.from(rawAnswers)..sort((a, b) {
          if (a.isBest != b.isBest) return a.isBest ? -1 : 1;
          if (a.authorVerified != b.authorVerified) return a.authorVerified ? -1 : 1;
          final likeCmp = b.likeCount.compareTo(a.likeCount);
          if (likeCmp != 0) return likeCmp;
          return b.createdAt.compareTo(a.createdAt);
        });
        break;
      case AnswerFilter.newest:
        answers = List<Answer>.from(rawAnswers)..sort((a, b) {
          return b.createdAt.compareTo(a.createdAt);
        });
        break;
      case AnswerFilter.all:
        answers = List<Answer>.from(rawAnswers)..sort((a, b) {
          return a.createdAt.compareTo(b.createdAt);
        });
        break;
    }
    final isAuthor = question.authorId == appState.currentUserId;

    return Scaffold(
      backgroundColor: canvasColor,
      appBar: AppBar(
        title: Text(
          question.subject,
          style: AppTypography.titleLarge.copyWith(fontSize: 18, color: primaryTextColor),
        ),
        backgroundColor: cardBg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: primaryTextColor),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.of(context).pop();
            } else if (widget.onNavigate != null) {
              widget.onNavigate!('/feed');
            }
          },
        ),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: primaryTextColor),
            onSelected: (val) async {
              if (val == 'edit') {
                _showEditQuestionDialog(context, question, appState);
              } else if (val == 'delete') {
                final confirm = await showAqentraConfirmDialog(
                  context: context,
                  title: 'Delete Question?',
                  message: 'Are you sure you want to delete this question? All answers and replies will also be permanently removed.',
                  confirmLabel: 'Delete',
                  isDestructive: true,
                );
                if (confirm == true) {
                  appState.deleteQuestion(question.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Question deleted'),
                        backgroundColor: AppColors.obsidian,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    if (Navigator.canPop(context)) {
                      Navigator.of(context).pop();
                    } else if (widget.onNavigate != null) {
                      widget.onNavigate!('/feed');
                    }
                  }
                }
              } else if (val == 'report') {
                showReportModal(
                  context,
                  targetType: 'question',
                  targetId: question.id,
                  targetPreview: '${question.title}: ${question.body}',
                );
              }
            },
            itemBuilder: (context) => [
              if (isAuthor) ...[
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18, color: AppColors.blurple),
                      SizedBox(width: 8),
                      Text('Edit Question', style: TextStyle(color: AppColors.obsidian)),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.coral),
                      SizedBox(width: 8),
                      Text('Delete Question', style: TextStyle(color: AppColors.coral)),
                    ],
                  ),
                ),
              ],
              const PopupMenuItem(
                value: 'report',
                child: Row(
                  children: [
                    Icon(Icons.flag_outlined, size: 18, color: AppColors.coral),
                    SizedBox(width: 8),
                    Text('Report', style: TextStyle(color: AppColors.coral)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Question Header Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(AppColors.borderRadius),
                        border: Border.all(color: borderColor, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Author Row
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: !question.isAnonymous && question.authorId.isNotEmpty
                                      ? () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => PublicProfileScreen(
                                                userId: question.authorId,
                                              ),
                                            ),
                                          );
                                        }
                                      : null,
                                  child: Row(
                                    children: [
                                      AqentraAvatar(
                                        imageUrl: question.isAnonymous
                                            ? null
                                            : appState.avatarForUser(
                                                question.authorId,
                                                fallback: question.authorAvatar,
                                              ),
                                        name: question.authorName,
                                        radius: 18,
                                        equippedCosmetic: question.isAnonymous
                                            ? null
                                            : appState.cosmeticForUser(question.authorId),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Text(
                                                  question.authorName,
                                                  style: AppTypography.titleMedium.copyWith(fontSize: 14, color: primaryTextColor),
                                                ),
                                                if (question.authorVerified) ...[
                                                  const SizedBox(width: 4),
                                                  const VerifiedBadge(size: 14),
                                                ],
                                              ],
                                            ),
                                            Text(
                                              question.academicLevel ?? 'Student',
                                              style: AppTypography.bodySmall.copyWith(fontSize: 11, color: mutedTextColor),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              SubjectPill(
                                subject: question.subject,
                                showPrefixHash: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Title
                          Text(
                            question.title,
                            style: AppTypography.titleLarge.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                              color: primaryTextColor,
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Body
                          Text(
                            question.body,
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 14,
                              height: 1.45,
                              color: isDark ? AppColors.darkText : AppColors.obsidian,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Images if any
                          if (question.imageUrls.isNotEmpty) ...[
                            QuestionImageGallery(
                              imageUrls: question.imageUrls,
                              singleImageHeight: 220,
                              multiImageHeight: 150,
                            ),
                            const SizedBox(height: 14),
                          ],

                          // Like & View Footer
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                onTap: () => appState.toggleLikeQuestion(question.id),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: question.isLiked ? AppColors.coralLight : AppColors.slateExtraLight,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        question.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                        size: 18,
                                        color: question.isLiked ? AppColors.coral : AppColors.slate,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${question.likeCount} Likes',
                                        style: AppTypography.bodySmall.copyWith(
                                          color: question.isLiked ? AppColors.coral : AppColors.slate,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  const Icon(Icons.remove_red_eye_outlined, size: 16, color: AppColors.slate),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${question.viewCount} views',
                                    style: AppTypography.bodySmall,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Answers Section Header (Facebook Style)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Answers (${rawAnswers.length})',
                              style: AppTypography.titleLarge.copyWith(fontSize: 17),
                            ),
                            if (rawAnswers.any((a) => a.isBest)) ...[
                              const SizedBox(width: 8),
                              const StatusPill(
                                label: 'Solved ✓',
                                color: AppColors.emerald,
                              ),
                            ],
                          ],
                        ),
                        if (rawAnswers.isNotEmpty)
                          InkWell(
                            key: const Key('facebook_sort_dropdown_trigger'),
                            onTap: () => _showFacebookSortModal(context),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _getFilterTitle(_selectedAnswerFilter),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? AppColors.darkText : AppColors.obsidian,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(Icons.arrow_drop_down_rounded, size: 20, color: mutedTextColor),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Answer Cards List
                    if (answers.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor, width: 1),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'No answers yet. Share your knowledge below!',
                          style: AppTypography.bodyMedium.copyWith(color: mutedTextColor),
                        ),
                      )
                    else
                      ...answers.map((answer) => _buildAnswerCard(context, answer, isAuthor, appState)),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // Inline Answer Composer Bottom Bar
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: cardBg,
                border: Border(top: BorderSide(color: borderColor, width: 1)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_answerError != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          _answerError!,
                          style: AppTypography.bodySmall.copyWith(color: AppColors.coral, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _answerController,
                            maxLines: 3,
                            minLines: 1,
                            style: TextStyle(color: primaryTextColor, fontSize: 14),
                            decoration: InputDecoration(
                              hintText: 'Write a helpful peer answer…',
                              hintStyle: TextStyle(color: mutedTextColor, fontSize: 14),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              fillColor: isDark ? AppColors.darkBorder.withValues(alpha: 0.3) : AppColors.canvas,
                              filled: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: borderColor),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AqentraButton(
                          label: 'Answer',
                          variant: ButtonVariant.primary,
                          isTactile: true,
                          icon: Icons.send_rounded,
                          onPressed: _handlePostAnswer,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getFilterTitle(AnswerFilter filter) {
    switch (filter) {
      case AnswerFilter.mostRelevant:
        return 'Most relevant';
      case AnswerFilter.newest:
        return 'Newest';
      case AnswerFilter.all:
        return 'All answers';
    }
  }

  void _showFacebookSortModal(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final primaryTextColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedTextColor = isDark ? AppColors.darkTextMuted : AppColors.slate;

    showModalBottomSheet(
      context: context,
      backgroundColor: cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: mutedTextColor.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Sort answers by',
                  style: AppTypography.titleLarge.copyWith(fontSize: 16, color: primaryTextColor),
                ),
                const SizedBox(height: 12),
                _buildSortOptionTile(
                  title: 'Most relevant',
                  subtitle: 'Verified tutors, best solutions, and highest upvoted peer answers appear first.',
                  isSelected: _selectedAnswerFilter == AnswerFilter.mostRelevant,
                  icon: Icons.auto_awesome_rounded,
                  onTap: () {
                    setState(() => _selectedAnswerFilter = AnswerFilter.mostRelevant);
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 8),
                _buildSortOptionTile(
                  title: 'Newest',
                  subtitle: 'All answers are shown with the newest answers first.',
                  isSelected: _selectedAnswerFilter == AnswerFilter.newest,
                  icon: Icons.access_time_rounded,
                  onTap: () {
                    setState(() => _selectedAnswerFilter = AnswerFilter.newest);
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 8),
                _buildSortOptionTile(
                  title: 'All answers',
                  subtitle: 'All answers are shown in chronological order.',
                  isSelected: _selectedAnswerFilter == AnswerFilter.all,
                  icon: Icons.list_alt_rounded,
                  onTap: () {
                    setState(() => _selectedAnswerFilter = AnswerFilter.all);
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSortOptionTile({
    required String title,
    required String subtitle,
    required bool isSelected,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedTextColor = isDark ? AppColors.darkTextMuted : AppColors.slate;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.blurple.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.blurple : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.blurple.withValues(alpha: 0.15)
                    : (isDark ? AppColors.darkBorder : AppColors.slateExtraLight),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 16,
                color: isSelected ? AppColors.blurple : mutedTextColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected ? AppColors.blurple : primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: mutedTextColor,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              const Icon(Icons.check_circle_rounded, color: AppColors.blurple, size: 20),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAnswerCard(
    BuildContext context,
    Answer answer,
    bool isAuthor,
    AppState appState,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryTextColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedTextColor = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final replies = appState.getRepliesForAnswer(answer.id);
    final isReplyExpanded = _expandedReplyAnswers.contains(answer.id);

    return Container(
      key: Key('answer_card_${answer.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppColors.borderRadius),
        border: Border.all(
          color: answer.isBest ? AppColors.emerald : borderColor,
          width: answer.isBest ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author & Best Badge Row
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: answer.authorId.isNotEmpty
                    ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PublicProfileScreen(
                              userId: answer.authorId,
                            ),
                          ),
                        );
                      }
                    : null,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AqentraAvatar(
                      imageUrl: appState.avatarForUser(
                        answer.authorId,
                        fallback: answer.authorAvatar,
                      ),
                      name: answer.authorName,
                      radius: 16,
                      equippedCosmetic: appState.cosmeticForUser(answer.authorId),
                    ),
                    const SizedBox(width: 10),
                  ],
                ),
              ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: answer.authorId.isNotEmpty
                      ? () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PublicProfileScreen(
                                userId: answer.authorId,
                              ),
                            ),
                          );
                        }
                      : null,
                  child: Row(
                    children: [
                      Text(
                        answer.authorName,
                        style: AppTypography.titleMedium.copyWith(fontSize: 14, color: primaryTextColor),
                      ),
                      if (answer.authorVerified) ...[
                        const SizedBox(width: 4),
                        const VerifiedBadge(size: 14),
                      ],
                    ],
                  ),
                ),
              ),
              if (answer.isBest)
                const StatusPill(
                  label: 'Best Answer',
                  color: AppColors.emerald,
                  icon: Icons.star_rounded,
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Answer Body
          Text(
            answer.body,
            style: AppTypography.bodyMedium.copyWith(
              fontSize: 14,
              height: 1.4,
              color: isDark ? AppColors.darkText : AppColors.obsidian,
            ),
          ),
          const SizedBox(height: 14),

          // Action Row (Like + Report Quick Action + Reply + Mark Best)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  // Like Button
                  InkWell(
                    onTap: () => appState.toggleLikeAnswer(answer.id),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            answer.isLiked ? Icons.thumb_up_rounded : Icons.thumb_up_alt_outlined,
                            size: 16,
                            color: answer.isLiked ? AppColors.blurple : mutedTextColor,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${answer.likeCount}',
                            style: AppTypography.bodySmall.copyWith(
                              color: answer.isLiked ? AppColors.blurple : mutedTextColor,
                              fontWeight: answer.isLiked ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Quick Report Flag Button
                  IconButton(
                    key: Key('report_answer_button_${answer.id}'),
                    icon: Icon(Icons.flag_outlined, size: 16, color: mutedTextColor),
                    tooltip: 'Report this answer',
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      showReportModal(
                        context,
                        targetType: 'answer',
                        targetId: answer.id,
                        targetPreview: '${answer.authorName}: ${answer.body}',
                      );
                    },
                  ),
                  if (answer.authorId == appState.currentUserId) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      key: Key('edit_answer_button_${answer.id}'),
                      icon: Icon(Icons.edit_outlined, size: 16, color: mutedTextColor),
                      tooltip: 'Edit this answer',
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(),
                      onPressed: () => _showEditAnswerDialog(context, answer, appState),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      key: Key('delete_answer_button_${answer.id}'),
                      icon: const Icon(Icons.delete_outline_rounded, size: 16, color: AppColors.coral),
                      tooltip: 'Delete this answer',
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(),
                      onPressed: () async {
                        final confirm = await showAqentraConfirmDialog(
                          context: context,
                          title: 'Delete Answer?',
                          message: 'Are you sure you want to delete this answer? All replies will also be removed.',
                          confirmLabel: 'Delete',
                          isDestructive: true,
                        );
                        if (confirm == true) {
                          appState.deleteAnswer(answer.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Answer deleted'),
                                backgroundColor: AppColors.obsidian,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                  const SizedBox(width: 8),
                  // If no replies exist, show quick inline reply button in action row
                  if (replies.isEmpty)
                    InkWell(
                      key: Key('reply_toggle_button_${answer.id}'),
                      onTap: () {
                        setState(() {
                          if (isReplyExpanded) {
                            _expandedReplyAnswers.remove(answer.id);
                          } else {
                            _expandedReplyAnswers.add(answer.id);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isReplyExpanded ? Icons.chat_bubble_rounded : Icons.chat_bubble_outline_rounded,
                              size: 16,
                              color: isReplyExpanded ? AppColors.blurple : mutedTextColor,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Reply',
                              style: AppTypography.bodySmall.copyWith(
                                color: isReplyExpanded ? AppColors.blurple : mutedTextColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),

              // Author can mark/unmark Best Answer
              if (isAuthor && !answer.isBest)
                TextButton.icon(
                  onPressed: () async {
                    final confirm = await showAqentraConfirmDialog(
                      context: context,
                      title: 'Mark as Best Answer?',
                      message: 'This will reward the tutor with +100 XP and mark your question as solved.',
                      confirmLabel: 'Mark Best',
                    );
                    if (confirm == true) {
                      appState.markBestAnswer(widget.questionId, answer.id);
                      if (context.mounted) {
                        XpRewardOverlay.show(
                          context,
                          xp: 50,
                          message: 'Best Answer Accepted!',
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.star_border_rounded, size: 16, color: AppColors.amberDark),
                  label: Text(
                    'Mark Best Answer',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.amberDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),

          // Dropdown Who Replied (Shown when replies exist)
          if (replies.isNotEmpty) ...[
            const SizedBox(height: 10),
            InkWell(
              key: Key('replies_dropdown_trigger_${answer.id}'),
              onTap: () {
                setState(() {
                  if (isReplyExpanded) {
                    _expandedReplyAnswers.remove(answer.id);
                  } else {
                    _expandedReplyAnswers.add(answer.id);
                  }
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkBorder.withValues(alpha: 0.25) : AppColors.slateExtraLight.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.slateLight,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    _buildFacepile(replies, isDark),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${replies.length} ${replies.length == 1 ? "reply" : "replies"} ',
                              style: const TextStyle(
                                color: AppColors.blurple,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                            TextSpan(
                              text: 'from ',
                              style: TextStyle(
                                color: mutedTextColor,
                                fontSize: 12,
                              ),
                            ),
                            TextSpan(
                              text: _buildReplySummaryNames(replies),
                              style: TextStyle(
                                color: primaryTextColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      isReplyExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: AppColors.blurple,
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Hidden Replies Container (Collapsible Thread)
          if (isReplyExpanded) ...[
            const SizedBox(height: 10),
            Container(
              margin: const EdgeInsets.only(top: 8, left: 4),
              padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: isDark ? AppColors.darkBorder : AppColors.slateLight.withValues(alpha: 0.9),
                    width: 2,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (replies.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'No replies yet. Be the first to start the discussion!',
                        style: AppTypography.bodySmall.copyWith(
                          fontStyle: FontStyle.italic,
                          color: mutedTextColor,
                        ),
                      ),
                    )
                  else ...[
                    // Limit replies and show "View previous replies (N)"
                    if (replies.length > _visibleRepliesLimit && !_showAllRepliesAnswers.contains(answer.id)) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          key: Key('view_previous_replies_${answer.id}'),
                          onTap: () {
                            setState(() {
                              _showAllRepliesAnswers.add(answer.id);
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.subdirectory_arrow_right_rounded, size: 16, color: AppColors.blurple),
                                const SizedBox(width: 6),
                                Text(
                                  'View previous replies (${replies.length - _visibleRepliesLimit})',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.blurple,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ] else if (replies.length > _visibleRepliesLimit && _showAllRepliesAnswers.contains(answer.id)) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          key: Key('hide_previous_replies_${answer.id}'),
                          onTap: () {
                            setState(() {
                              _showAllRepliesAnswers.remove(answer.id);
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.unfold_less_rounded, size: 13, color: mutedTextColor),
                                const SizedBox(width: 4),
                                Text(
                                  'Show fewer replies',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: mutedTextColor,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                    ...(replies.length > _visibleRepliesLimit && !_showAllRepliesAnswers.contains(answer.id)
                            ? replies.sublist(replies.length - _visibleRepliesLimit)
                            : replies)
                        .map((reply) => _buildReplyItem(
                              context,
                              reply,
                              appState,
                              isDark,
                              primaryTextColor,
                              mutedTextColor,
                              borderColor,
                            )),
                  ],
                  const SizedBox(height: 8),
                  // FB Lite Replying To Target Banner
                  if (_replyingToAuthorName[answer.id] != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkBorder.withValues(alpha: 0.4)
                                  : AppColors.blurple.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.reply_rounded, size: 13, color: AppColors.blurple),
                                const SizedBox(width: 4),
                                Text(
                                  'Replying to ${_replyingToAuthorName[answer.id]}',
                                  style: const TextStyle(
                                    color: AppColors.blurple,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                InkWell(
                                  key: Key('cancel_replying_to_${answer.id}'),
                                  onTap: () {
                                    setState(() {
                                      _replyingToReplyId[answer.id] = null;
                                      _replyingToAuthorName[answer.id] = null;
                                      final controller = _getReplyController(answer.id);
                                      controller.clear();
                                    });
                                  },
                                  child: const Icon(Icons.close_rounded, size: 14, color: AppColors.slate),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  // FB Lite Docked Reply Composer
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      AqentraAvatar(
                        name: appState.currentUser?.displayName ?? 'Me',
                        imageUrl: appState.currentUser?.avatarUrl,
                        radius: 12,
                        equippedCosmetic: appState.currentUser?.equippedCosmetic,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: Key('reply_input_${answer.id}'),
                          controller: _getReplyController(answer.id),
                          minLines: 1,
                          maxLines: 3,
                          style: TextStyle(color: primaryTextColor, fontSize: 12.5),
                          decoration: InputDecoration(
                            hintText: 'Reply to ${answer.authorName}…',
                            hintStyle: TextStyle(color: mutedTextColor, fontSize: 12),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            fillColor: isDark ? AppColors.darkCardBg : AppColors.canvas,
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: BorderSide(color: borderColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: BorderSide(color: borderColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20),
                              borderSide: const BorderSide(color: AppColors.blurple, width: 1.5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        key: Key('submit_reply_button_${answer.id}'),
                        onTap: () => _handlePostReply(answer.id),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.blurple,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Text(
                            'Post',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFacepile(List<AnswerReply> replies, bool isDark) {
    final uniqueReplies = <String, AnswerReply>{};
    for (final r in replies) {
      uniqueReplies.putIfAbsent(r.authorId, () => r);
    }
    final displayed = uniqueReplies.values.take(3).toList();
    if (displayed.isEmpty) return const SizedBox.shrink();

    const double avatarRadius = 10;
    const double overlap = 14;
    final totalWidth = avatarRadius * 2 + (displayed.length - 1) * overlap;

    return SizedBox(
      width: totalWidth,
      height: avatarRadius * 2,
      child: Stack(
        children: [
          for (int i = 0; i < displayed.length; i++)
            Positioned(
              left: i * overlap,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? AppColors.darkCardBg : Colors.white,
                    width: 1.5,
                  ),
                ),
                child: AqentraAvatar(
                  name: displayed[i].authorName,
                  imageUrl: displayed[i].authorAvatar,
                  radius: avatarRadius,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _buildReplySummaryNames(List<AnswerReply> replies) {
    final names = <String>[];
    for (final r in replies) {
      if (!names.contains(r.authorName)) {
        names.add(r.authorName);
      }
    }
    if (names.isEmpty) return '';
    if (names.length == 1) return names[0];
    if (names.length == 2) return '${names[0]} and ${names[1]}';
    return '${names[0]}, ${names[1]}, and ${names.length - 2} other${names.length - 2 > 1 ? "s" : ""}';
  }

  String _formatReplyTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes.clamp(1, 59)}m';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h';
    } else {
      return '${diff.inDays}d';
    }
  }

  Widget _buildReplyItem(
    BuildContext context,
    AnswerReply reply,
    AppState appState,
    bool isDark,
    Color primaryTextColor,
    Color mutedTextColor,
    Color borderColor,
  ) {
    final isNested = reply.parentReplyId != null;

    return Padding(
      key: Key('reply_item_${reply.id}'),
      padding: EdgeInsets.only(left: isNested ? 18 : 0, bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isNested) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, right: 4),
              child: Icon(
                Icons.subdirectory_arrow_right_rounded,
                size: 14,
                color: isDark ? AppColors.darkBorder : AppColors.slateLight,
              ),
            ),
          ],
          AqentraAvatar(
            name: reply.authorName,
            imageUrl: reply.authorAvatar,
            radius: isNested ? 11 : 12,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FB Lite High-Density Container
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkBorder.withValues(alpha: 0.3) : const Color(0xFFF2F4F7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            reply.authorName,
                            style: AppTypography.titleMedium.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: primaryTextColor,
                            ),
                          ),
                          if (reply.authorVerified) ...[
                            const SizedBox(width: 4),
                            const VerifiedBadge(size: 11),
                          ],
                          if (reply.replyingToName != null) ...[
                            const SizedBox(width: 4),
                            Icon(Icons.arrow_right_rounded, size: 14, color: mutedTextColor),
                            Text(
                              reply.replyingToName!,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.blurple,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        reply.body,
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 12.5,
                          height: 1.35,
                          color: isDark ? AppColors.darkText : AppColors.obsidian,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                // FB Lite Inline Action Line (Like · Reply · [time] · Report)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Row(
                    children: [
                      InkWell(
                        key: Key('like_reply_button_${reply.id}'),
                        onTap: () => appState.toggleLikeReply(reply.id),
                        borderRadius: BorderRadius.circular(4),
                        child: Text(
                          reply.isLiked
                              ? (reply.likeCount > 0 ? 'Liked (${reply.likeCount})' : 'Liked')
                              : (reply.likeCount > 0 ? 'Like (${reply.likeCount})' : 'Like'),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: reply.isLiked ? FontWeight.w700 : FontWeight.w600,
                            color: reply.isLiked ? AppColors.blurple : mutedTextColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('·', style: TextStyle(color: mutedTextColor, fontSize: 10.5)),
                      const SizedBox(width: 6),
                      InkWell(
                        key: Key('reply_to_reply_button_${reply.id}'),
                        onTap: () {
                          setState(() {
                            _replyingToReplyId[reply.answerId] = reply.id;
                            _replyingToAuthorName[reply.answerId] = reply.authorName;
                            final controller = _getReplyController(reply.answerId);
                            final tag = '@${reply.authorName} ';
                            if (!controller.text.startsWith(tag)) {
                              controller.text = '$tag${controller.text}';
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(4),
                        child: Text(
                          'Reply',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: mutedTextColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('·', style: TextStyle(color: mutedTextColor, fontSize: 10.5)),
                      const SizedBox(width: 6),
                      Text(
                        _formatReplyTime(reply.createdAt),
                        style: TextStyle(color: mutedTextColor, fontSize: 10.5),
                      ),
                      if (reply.authorId == appState.currentUserId) ...[
                        const SizedBox(width: 6),
                        Text('·', style: TextStyle(color: mutedTextColor, fontSize: 10.5)),
                        const SizedBox(width: 6),
                        InkWell(
                          key: Key('edit_reply_button_${reply.id}'),
                          onTap: () => _showEditReplyDialog(context, reply, appState),
                          borderRadius: BorderRadius.circular(4),
                          child: const Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.blurple,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text('·', style: TextStyle(color: mutedTextColor, fontSize: 10.5)),
                        const SizedBox(width: 6),
                        InkWell(
                          key: Key('delete_reply_button_${reply.id}'),
                          onTap: () async {
                            final confirm = await showAqentraConfirmDialog(
                              context: context,
                              title: 'Delete Reply?',
                              message: 'Are you sure you want to delete this reply?',
                              confirmLabel: 'Delete',
                              isDestructive: true,
                            );
                            if (confirm == true) {
                              appState.deleteAnswerReply(reply.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Reply deleted'),
                                    backgroundColor: AppColors.obsidian,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            }
                          },
                          borderRadius: BorderRadius.circular(4),
                          child: const Text(
                            'Delete',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.coral,
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      IconButton(
                        key: Key('report_reply_button_${reply.id}'),
                        icon: Icon(Icons.flag_outlined, size: 12, color: mutedTextColor),
                        tooltip: 'Report this reply',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () {
                          showReportModal(
                            context,
                            targetType: 'reply',
                            targetId: reply.id,
                            targetPreview: '${reply.authorName}: ${reply.body}',
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
