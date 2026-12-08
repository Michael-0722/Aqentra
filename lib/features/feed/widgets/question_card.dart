import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/aqentra_avatar.dart';
import '../../../core/widgets/hover_card.dart';
import '../../../core/widgets/question_image_gallery.dart';
import '../../../core/widgets/subject_pill.dart';
import '../../../core/widgets/verified_badge.dart';
import '../../../models/question_model.dart';

class QuestionCard extends StatelessWidget {
  final Question question;
  final VoidCallback? onTap;
  final VoidCallback? onLike;
  final VoidCallback? onReport;
  final VoidCallback? onDelete;

  const QuestionCard({
    super.key,
    required this.question,
    this.onTap,
    this.onLike,
    this.onReport,
    this.onDelete,
  });

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes.clamp(1, 59)}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryTextColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedTextColor = isDark ? AppColors.darkTextMuted : AppColors.slate;

    return HoverCard(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.borderRadius),
          side: BorderSide(color: borderColor, width: 1),
        ),
        elevation: 0,
        color: cardBg,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppColors.borderRadius),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Author Row
                Row(
                  children: [
                    AqentraAvatar(
                      imageUrl: question.authorAvatar,
                      name: question.authorName,
                      radius: 16,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              question.authorName,
                              style: AppTypography.titleMedium.copyWith(
                                fontSize: 14,
                                color: primaryTextColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (question.authorVerified) ...[
                            const SizedBox(width: 4),
                            const VerifiedBadge(size: 14),
                          ],
                        ],
                      ),
                    ),
                    Text(
                      _formatTimeAgo(question.createdAt),
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 12,
                        color: mutedTextColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    PopupMenuButton<String>(
                      key: Key('question_card_menu_${question.id}'),
                      icon: Icon(Icons.more_horiz_rounded, size: 18, color: mutedTextColor),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'More options',
                      onSelected: (val) {
                        if (val == 'delete') {
                          onDelete?.call();
                        } else if (val == 'report') {
                          onReport?.call();
                        }
                      },
                      itemBuilder: (context) => [
                        if (onDelete != null)
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline_rounded, size: 16, color: AppColors.coral),
                                SizedBox(width: 8),
                                Text('Delete Question', style: TextStyle(color: AppColors.coral, fontSize: 13)),
                              ],
                            ),
                          ),
                        const PopupMenuItem(
                          value: 'report',
                          child: Row(
                            children: [
                              Icon(Icons.flag_outlined, size: 16, color: AppColors.coral),
                              SizedBox(width: 8),
                              Text('Report', style: TextStyle(color: AppColors.coral, fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Subject Pill & Level
                Row(
                  children: [
                    SubjectPill(
                      subject: question.subject,
                      showPrefixHash: true,
                    ),
                    if (question.academicLevel != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkBorder.withValues(alpha: 0.5) : AppColors.slateExtraLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          question.academicLevel!,
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11,
                            color: mutedTextColor,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),

                // Title
                Text(
                  question.title,
                  style: AppTypography.titleLarge.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: primaryTextColor,
                  ),
                ),
                const SizedBox(height: 6),

                // Body preview
                Text(
                  question.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    color: mutedTextColor,
                    height: 1.4,
                  ),
                ),
                if (question.imageUrls.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  QuestionImageGallery(
                    imageUrls: question.imageUrls,
                    singleImageHeight: 170,
                    multiImageHeight: 120,
                  ),
                ],
                const SizedBox(height: 14),

                // Metrics Footer (Likes, Answers, Views)
                Row(
                  children: [
                    // Like Button
                    InkWell(
                      onTap: onLike,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              question.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              size: 18,
                              color: question.isLiked ? AppColors.coral : mutedTextColor,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${question.likeCount}',
                              style: AppTypography.bodySmall.copyWith(
                                color: question.isLiked ? AppColors.coral : mutedTextColor,
                                fontWeight: question.isLiked ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Answers
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chat_bubble_outline_rounded, size: 16, color: mutedTextColor),
                        const SizedBox(width: 5),
                        Text(
                          '${question.answerCount}',
                          style: AppTypography.bodySmall.copyWith(color: mutedTextColor),
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),

                    // Views
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.remove_red_eye_outlined, size: 16, color: mutedTextColor),
                        const SizedBox(width: 5),
                        Text(
                          '${question.viewCount}',
                          style: AppTypography.bodySmall.copyWith(color: mutedTextColor),
                        ),
                      ],
                    ),
                    if (question.answerCount == 0) ...[
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.emerald.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '+30 XP',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isDark ? AppColors.emerald : AppColors.emeraldDark,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
