import 'package:flutter/material.dart';
import '../../../core/constants/academic_catalog.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/aqentra_avatar.dart';
import '../../../core/widgets/aqentra_bottom_sheet.dart';
import '../../../core/widgets/aqentra_button.dart';
import '../../../core/widgets/aqentra_text_field.dart';
import '../../../core/widgets/verified_badge.dart';
import '../../../models/person_model.dart';
import '../../../state/app_state.dart';

class RequestTutoringSheet extends StatefulWidget {
  final Person tutor;
  final void Function(String subject, String description, DateTime scheduledAt)? onSubmit;

  const RequestTutoringSheet({
    super.key,
    required this.tutor,
    this.onSubmit,
  });

  static Future<void> show({
    required BuildContext context,
    required Person tutor,
    void Function(String subject, String description, DateTime scheduledAt)? onSubmit,
  }) {
    return showAqentraBottomSheet(
      context: context,
      title: 'Request Tutoring',
      child: RequestTutoringSheet(
        tutor: tutor,
        onSubmit: onSubmit,
      ),
    );
  }

  @override
  State<RequestTutoringSheet> createState() => _RequestTutoringSheetState();
}

class _RequestTutoringSheetState extends State<RequestTutoringSheet> {
  String? _selectedSubject;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  final TextEditingController _notesController = TextEditingController();
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now().add(const Duration(days: 1));
    _selectedTime = const TimeOfDay(hour: 14, minute: 0);
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  void _handleSubmit() {
    if (_selectedSubject == null || _selectedSubject!.isEmpty) {
      setState(() {
        _errorMessage = 'Please select a subject';
      });
      return;
    }

    final scheduled = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    if (widget.onSubmit != null) {
      widget.onSubmit!(
        _selectedSubject!,
        _notesController.text.trim(),
        scheduled,
      );
    } else {
      final appState = AqentraScope.of(context);
      appState.requestTutoring(
        tutorId: widget.tutor.id,
        subject: _selectedSubject!,
        description: _notesController.text.trim(),
        scheduledAt: scheduled,
      );
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🎉 Tutoring request sent to ${widget.tutor.displayName}!'),
          backgroundColor: AppColors.emerald,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableSubjects = widget.tutor.subjects.isNotEmpty
        ? widget.tutor.subjects
        : AcademicCatalog.subjects;

    final dateFormatted = '${_selectedDate.month}/${_selectedDate.day}/${_selectedDate.year}';
    final hour = _selectedTime.hourOfPeriod == 0 ? 12 : _selectedTime.hourOfPeriod;
    final period = _selectedTime.period == DayPeriod.am ? 'AM' : 'PM';
    final minuteStr = _selectedTime.minute.toString().padLeft(2, '0');
    final timeFormatted = '$hour:$minuteStr $period';

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tutor Summary Header
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.slateLight),
            ),
            child: Row(
              children: [
                AqentraAvatar(
                  imageUrl: widget.tutor.avatarUrl,
                  name: widget.tutor.displayName,
                  radius: 22,
                  showOnlineDot: true,
                  isOnline: widget.tutor.isOnline,
                  equippedCosmetic: widget.tutor.equippedCosmetic,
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
                              widget.tutor.displayName,
                              style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (widget.tutor.isVerified) ...[
                            const SizedBox(width: 6),
                            const VerifiedBadge(size: 16),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.tutor.schoolName ?? 'Campus Tutor',
                        style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Escrow & Rate Preview
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.amber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.amberDark.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  widget.tutor.hourlyRate > 0
                      ? Icons.lock_outline_rounded
                      : Icons.volunteer_activism_outlined,
                  size: 18,
                  color: AppColors.amberDark,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.tutor.hourlyRate > 0
                        ? 'Tutor Rate: ₱${widget.tutor.hourlyRate.round()}/hr (held safely in escrow)'
                        : 'Volunteer Peer Tutor: ₱0/hr (Free session)',
                    style: AppTypography.bodySmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.amberDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Subject Selection
          Text(
            'Select Subject *',
            style: AppTypography.labelLarge.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: availableSubjects.map((subj) {
              final isSelected = _selectedSubject == subj;
              return ChoiceChip(
                key: Key('subject_chip_$subj'),
                label: Text(subj),
                selected: isSelected,
                selectedColor: AppColors.blurple,
                backgroundColor: AppColors.canvas,
                labelStyle: AppTypography.labelMedium.copyWith(
                  color: isSelected ? Colors.white : AppColors.obsidian,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected ? AppColors.blurple : AppColors.slateLight,
                  ),
                ),
                onSelected: (val) {
                  setState(() {
                    _selectedSubject = val ? subj : null;
                    if (_selectedSubject != null) {
                      _errorMessage = null;
                    }
                  });
                },
              );
            }).toList(),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 6),
            Text(
              _errorMessage!,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.coral,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),

          // Date & Time Row
          Text(
            'Session Schedule',
            style: AppTypography.labelLarge.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.blurple),
                  label: Text(
                    dateFormatted,
                    style: AppTypography.bodyMedium.copyWith(color: AppColors.obsidian),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    side: const BorderSide(color: AppColors.slateLight),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.access_time_rounded, size: 16, color: AppColors.blurple),
                  label: Text(
                    timeFormatted,
                    style: AppTypography.bodyMedium.copyWith(color: AppColors.obsidian),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    side: const BorderSide(color: AppColors.slateLight),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Description / Topic notes
          AqentraTextField(
            label: 'What do you need help with?',
            hint: 'e.g., Recursion trees, proofs, preparing for midterm exam...',
            controller: _notesController,
            maxLines: 3,
          ),
          const SizedBox(height: 24),

          // Submit CTA
          AqentraButton(
            label: 'Send Tutoring Request',
            variant: ButtonVariant.primary,
            isFullWidth: true,
            isTactile: true,
            onPressed: _handleSubmit,
          ),
        ],
      ),
    );
  }
}
