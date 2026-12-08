import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/aqentra_bottom_sheet.dart';
import '../../../core/widgets/aqentra_button.dart';
import '../../../models/tutoring_model.dart';
import '../../../state/app_state.dart';

class RateSessionSheet extends StatefulWidget {
  final TutoringSession session;

  const RateSessionSheet({
    super.key,
    required this.session,
  });

  static Future<bool?> show(
    BuildContext context, {
    required TutoringSession session,
  }) {
    return showAqentraBottomSheet<bool>(
      context: context,
      title: 'Rate Session with ${session.tutorName ?? 'Tutor'}',
      child: RateSessionSheet(session: session),
    );
  }

  @override
  State<RateSessionSheet> createState() => _RateSessionSheetState();
}

class _RateSessionSheetState extends State<RateSessionSheet> {
  static const double _starBoxSize = 40.0;
  static const int _maxCommentLength = 240;

  double _rating = 5.0;
  final TextEditingController _commentController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _descriptorFor(double val) {
    if (val >= 5.0) return 'Outstanding tutor!';
    if (val >= 4.5) return 'Excellent & very clear';
    if (val >= 4.0) return 'Great session';
    if (val >= 3.0) return 'Helpful overall';
    if (val >= 2.0) return 'Needs improvement';
    return 'Fell short of expectations';
  }

  String _hintFor(double val) {
    if (val >= 4.5) {
      return 'What worked well? (e.g., explained Dijkstra step-by-step...)';
    }
    if (val >= 3.0) {
      return 'What worked well, and what could make future sessions even better?';
    }
    return 'Tell your tutor why this rating is low so they can improve...';
  }

  void _updateFromLocalDx(double dx) {
    const totalWidth = _starBoxSize * 5;
    final clampedDx = dx.clamp(1.0, totalWidth);
    final raw = (clampedDx / totalWidth) * 5.0;
    final stepped = ((raw * 2).ceil() / 2.0).clamp(1.0, 5.0);
    if (stepped != _rating || _error != null) {
      setState(() {
        _rating = stepped;
        _error = null;
      });
    }
  }

  void _nudge(double delta) {
    final next = ((_rating + delta) * 2).round() / 2.0;
    final clamped = next.clamp(1.0, 5.0);
    setState(() {
      _rating = clamped;
      _error = null;
    });
  }

  void _submit() {
    final trimmed = _commentController.text.trim();
    if (_rating <= 2.5 && trimmed.length < 8) {
      setState(() {
        _error = 'Please add at least 8 characters explaining why this rating is low.';
      });
      return;
    }

    final appState = AqentraScope.of(context);
    final ok = appState.submitSessionRating(
      sessionId: widget.session.id,
      rating: _rating,
      comment: trimmed,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Rated ${widget.session.tutorName ?? 'tutor'} ★ ${_rating.toStringAsFixed(1)}!',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.emeraldDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      setState(() => _error = appState.errorMessage ?? 'Unable to submit rating.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final innerBg = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final cardBg = isDark ? AppColors.darkCardBg : Colors.white;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final requiresReason = _rating <= 2.5;
    final charCount = _commentController.text.length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Verified ${widget.session.subject} · ${widget.session.durationMinutes} min',
          style: AppTypography.bodySmall.copyWith(color: mutedText, fontSize: 12),
        ),
        const SizedBox(height: 14),

        // Interactive Half-Star Selector (tap left/right half, drag, or -½ / +½)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          decoration: BoxDecoration(
            color: innerBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildNudgeButton(
                      key: const Key('rate_minus_half_btn'),
                      label: '-½',
                      onTap: () => _nudge(-0.5),
                      cardBg: cardBg,
                      borderColor: borderColor,
                      primaryText: primaryText,
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      key: const Key('rate_half_star_gesture'),
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) => _updateFromLocalDx(details.localPosition.dx),
                      onHorizontalDragStart: (details) =>
                          _updateFromLocalDx(details.localPosition.dx),
                      onHorizontalDragUpdate: (details) =>
                          _updateFromLocalDx(details.localPosition.dx),
                      child: SizedBox(
                        width: _starBoxSize * 5,
                        height: _starBoxSize,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(5, (idx) {
                            final starNum = idx + 1;
                            final IconData icon;
                            final Color color;
                            if (_rating >= starNum) {
                              icon = Icons.star_rounded;
                              color = AppColors.amber;
                            } else if (_rating >= starNum - 0.5) {
                              icon = Icons.star_half_rounded;
                              color = AppColors.amber;
                            } else {
                              icon = Icons.star_outline_rounded;
                              color = mutedText.withValues(alpha: 0.4);
                            }
                            return SizedBox(
                              key: Key('rate_star_$starNum'),
                              width: _starBoxSize,
                              height: _starBoxSize,
                              child: Icon(icon, size: 35, color: color),
                            );
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildNudgeButton(
                      key: const Key('rate_plus_half_btn'),
                      label: '+½',
                      onTap: () => _nudge(0.5),
                      cardBg: cardBg,
                      borderColor: borderColor,
                      primaryText: primaryText,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    key: const Key('rate_score_pill'),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: isDark ? 0.22 : 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_rating.toStringAsFixed(1)} ★',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: isDark ? AppColors.amber : AppColors.amberDark,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _descriptorFor(_rating),
                      key: const Key('rate_star_description'),
                      style: AppTypography.labelMedium.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Tap left/right half of a star or slide across',
                style: TextStyle(fontSize: 11, color: mutedText),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Why did you give this rating?
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Why did you give this rating?',
                style: AppTypography.titleMedium.copyWith(fontSize: 13.5, color: primaryText),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '$charCount / $_maxCommentLength',
              key: const Key('rate_char_count'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: mutedText,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('rate_comment_input'),
          controller: _commentController,
          maxLines: 3,
          maxLength: _maxCommentLength,
          onChanged: (_) => setState(() => _error = null),
          style: TextStyle(fontSize: 13.5, color: primaryText),
          decoration: InputDecoration(
            hintText: _hintFor(_rating),
            hintStyle: TextStyle(fontSize: 12.5, color: mutedText),
            counterText: '',
            filled: true,
            fillColor: innerBg,
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.blurple, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          requiresReason
              ? 'Required for ratings of 2.5 ★ or below (min 8 characters).'
              : 'Optional — explain why you gave this score for future UM students.',
          key: const Key('rate_reason_helper'),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: requiresReason ? FontWeight.w700 : FontWeight.w500,
            color: requiresReason ? AppColors.coral : mutedText,
          ),
        ),

        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: const TextStyle(
              color: AppColors.coral,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 18),

        Row(
          children: [
            TextButton(
              key: const Key('rate_later_btn'),
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Later',
                style: TextStyle(color: mutedText, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AqentraButton(
                key: const Key('rate_submit_btn'),
                label: 'Submit Rating ★',
                variant: ButtonVariant.primary,
                isFullWidth: true,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNudgeButton({
    required Key key,
    required String label,
    required VoidCallback onTap,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: cardBg,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: primaryText,
          ),
        ),
      ),
    );
  }
}
