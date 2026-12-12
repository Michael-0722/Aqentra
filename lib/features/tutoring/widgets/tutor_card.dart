import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/aqentra_avatar.dart';
import '../../../core/widgets/aqentra_button.dart';
import '../../../core/widgets/hover_card.dart';
import '../../../core/widgets/scholar_level_pill.dart';
import '../../../core/widgets/subject_pill.dart';
import '../../../core/widgets/verified_badge.dart';
import '../../../models/person_model.dart';
import '../../../state/seed_data.dart';

class TutorCard extends StatelessWidget {
  final Person tutor;
  final int? reviewCount;
  final VoidCallback? onTap;
  final VoidCallback? onRequest;

  const TutorCard({
    super.key,
    required this.tutor,
    this.reviewCount,
    this.onTap,
    this.onRequest,
  });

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
                // Header: Avatar, Name, Verified, Online, Star Rating
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AqentraAvatar(
                      imageUrl: tutor.avatarUrl,
                      name: tutor.displayName,
                      radius: 24,
                      showOnlineDot: true,
                      isOnline: tutor.isOnline,
                      equippedCosmetic: tutor.equippedCosmetic,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  tutor.displayName,
                                  style: AppTypography.titleMedium.copyWith(
                                    fontSize: 16,
                                    color: primaryTextColor,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (tutor.isVerified) ...[
                                const SizedBox(width: 4),
                                const VerifiedBadge(size: 16),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  tutor.schoolName ?? 'Campus Peer Tutor',
                                  style: AppTypography.bodySmall.copyWith(
                                    fontSize: 12,
                                    color: mutedTextColor,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              ScholarLevelPill(xp: tutor.xp, compact: true),
                              if (tutor.equippedBadges.isNotEmpty) ...[
                                const SizedBox(width: 5),
                                ...tutor.equippedBadges.take(2).map((badgeId) {
                                  final ach = SeedData.achievements
                                      .where((a) => a.id == badgeId)
                                      .firstOrNull;
                                  if (ach == null) return const SizedBox.shrink();
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 3),
                                    child: Tooltip(
                                      message: ach.title,
                                      child: Text(ach.icon, style: const TextStyle(fontSize: 12)),
                                    ),
                                  );
                                }),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Rating Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.amber.withValues(alpha: 0.18) : AppColors.amberLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.amber.withValues(alpha: isDark ? 0.35 : 0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('⭐', style: TextStyle(fontSize: 12)),
                          const SizedBox(width: 3),
                          Text(
                            reviewCount != null && reviewCount! > 0
                                ? '${tutor.rating.toStringAsFixed(1)} ($reviewCount)'
                                : tutor.rating.toStringAsFixed(1),
                            style: AppTypography.labelPill.copyWith(
                              color: isDark ? AppColors.amber : AppColors.amberDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Bio if present
                if (tutor.bio != null && tutor.bio!.isNotEmpty) ...[
                  Text(
                    tutor.bio!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      color: mutedTextColor,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Subjects
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tutor.subjects.map((subj) {
                    return SubjectPill(
                      subject: subj,
                      showPrefixHash: true,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),

                // Availability Schedule line
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 14, color: mutedTextColor),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${tutor.availableDays.join(', ')} · ${tutor.availableWindow}',
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 12,
                          color: mutedTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Footer: Hourly Rate, Session Count & Request Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          tutor.isFreeVolunteer ? 'Free Volunteer' : '₱${tutor.hourlyRate.toInt()}/hr',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: tutor.isFreeVolunteer ? AppColors.blurple : (isDark ? Colors.amberAccent : AppColors.amberDark),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('•', style: TextStyle(color: mutedTextColor, fontSize: 10)),
                        const SizedBox(width: 8),
                        Icon(Icons.history_edu_rounded, size: 15, color: mutedTextColor),
                        const SizedBox(width: 4),
                        Text(
                          '${tutor.sessionCount} sessions',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 12,
                            color: mutedTextColor,
                          ),
                        ),
                      ],
                    ),
                    AqentraButton(
                      label: 'Request Tutoring',
                      variant: ButtonVariant.secondary,
                      isTactile: true,
                      onPressed: onRequest,
                    ),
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
