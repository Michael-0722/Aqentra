import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../../state/app_state.dart';
import 'aqentra_button.dart';

Future<bool?> showReportModal(
  BuildContext context, {
  required String targetType,
  required String targetId,
  String? targetPreview,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => ReportModal(
      targetType: targetType,
      targetId: targetId,
      targetPreview: targetPreview,
    ),
  );
}

class ReportModal extends StatefulWidget {
  final String targetType;
  final String targetId;
  final String? targetPreview;

  const ReportModal({
    super.key,
    required this.targetType,
    required this.targetId,
    this.targetPreview,
  });

  @override
  State<ReportModal> createState() => _ReportModalState();
}

class _ReportModalState extends State<ReportModal> {
  final List<String> _reasons = const [
    'Spam or commercial solicitation',
    'Inappropriate or offensive content',
    'Academic dishonesty or cheating',
    'Incorrect or misleading information',
    'Harassment or personal attack',
  ];

  late String _selectedReason;
  final TextEditingController _detailsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedReason = _reasons.first;
  }

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final appState = AqentraScope.of(context);
    final additionalDetails = _detailsController.text.trim();
    final finalReason = additionalDetails.isNotEmpty
        ? '$_selectedReason ($additionalDetails)'
        : _selectedReason;

    appState.submitReport(
      targetType: widget.targetType,
      targetId: widget.targetId,
      targetPreview: widget.targetPreview,
      reason: finalReason,
    );

    Navigator.of(context).pop(true);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Report submitted. Thank you for keeping campus safe!'),
        backgroundColor: AppColors.blurple,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final primaryTextColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedTextColor = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: dialogBg,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.coral.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.flag_rounded, size: 20, color: AppColors.coral),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Report Content',
                          style: AppTypography.titleLarge.copyWith(
                            fontSize: 18,
                            color: primaryTextColor,
                          ),
                        ),
                        Text(
                          'Flagged for student moderation',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11,
                            color: mutedTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 20, color: mutedTextColor),
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Target Preview if any
              if (widget.targetPreview != null && widget.targetPreview!.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkBorder.withValues(alpha: 0.3) : AppColors.slateExtraLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    widget.targetPreview!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: mutedTextColor),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              Text(
                'Why are you reporting this?',
                style: AppTypography.titleMedium.copyWith(fontSize: 13, color: primaryTextColor),
              ),
              const SizedBox(height: 8),

              // Reasons Radio List
              ..._reasons.map((reason) {
                final isSel = _selectedReason == reason;
                return InkWell(
                  key: Key('report_reason_${reason.split(' ').first}'),
                  onTap: () => setState(() => _selectedReason = reason),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: Row(
                      children: [
                        Icon(
                          isSel ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                          size: 18,
                          color: isSel ? AppColors.blurple : mutedTextColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            reason,
                            style: TextStyle(
                              fontSize: 13,
                              color: isSel ? primaryTextColor : mutedTextColor,
                              fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),

              // Additional Details Input
              TextField(
                controller: _detailsController,
                maxLines: 2,
                style: TextStyle(color: primaryTextColor, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Additional details or context (optional)...',
                  hintStyle: TextStyle(color: mutedTextColor, fontSize: 13),
                  fillColor: isDark ? AppColors.darkBorder.withValues(alpha: 0.25) : AppColors.canvas,
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
              const SizedBox(height: 20),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(
                      'Cancel',
                      style: AppTypography.buttonText.copyWith(color: mutedTextColor, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AqentraButton(
                    key: const Key('submit_report_button'),
                    label: 'Submit Report',
                    variant: ButtonVariant.danger,
                    isTactile: true,
                    onPressed: _handleSubmit,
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
