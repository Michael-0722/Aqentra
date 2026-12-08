import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/aqentra_bottom_sheet.dart';
import '../../../core/widgets/aqentra_button.dart';
import '../../../models/person_model.dart';
import '../../../state/app_state.dart';

class CustomizeScheduleSheet extends StatefulWidget {
  final Person tutor;
  final double platformFeePercent;
  final void Function({
    required double hourlyRate,
    required List<String> availableDays,
    required String availableWindow,
    required List<int> supportedDurations,
  }) onSave;

  const CustomizeScheduleSheet({
    super.key,
    required this.tutor,
    required this.platformFeePercent,
    required this.onSave,
  });

  static Future<void> show(BuildContext context, {required Person tutor}) {
    final appState = AqentraScope.of(context);
    return showAqentraBottomSheet(
      context: context,
      title: 'Customize Schedule & Pricing',
      child: CustomizeScheduleSheet(
        tutor: tutor,
        platformFeePercent: appState.platformFeePercent,
        onSave: ({
          required hourlyRate,
          required availableDays,
          required availableWindow,
          required supportedDurations,
        }) {
          final ok = appState.updateTutorScheduleAndPricing(
            tutorId: tutor.id,
            hourlyRate: hourlyRate,
            availableDays: availableDays,
            availableWindow: availableWindow,
            supportedDurations: supportedDurations,
          );
          if (!context.mounted) return;
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                ok
                    ? 'Updated your Tutor Desk schedule & pricing!'
                    : (appState.errorMessage ?? 'Unable to update schedule.'),
                style: const TextStyle(color: Colors.white),
              ),
              backgroundColor: ok ? AppColors.emeraldDark : AppColors.coral,
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
    );
  }

  @override
  State<CustomizeScheduleSheet> createState() => _CustomizeScheduleSheetState();
}

class _CustomizeScheduleSheetState extends State<CustomizeScheduleSheet> {
  static const List<MapEntry<String, String>> _weekDays = [
    MapEntry('Mon', 'M'),
    MapEntry('Tue', 'T'),
    MapEntry('Wed', 'W'),
    MapEntry('Thu', 'Th'),
    MapEntry('Fri', 'F'),
    MapEntry('Sat', 'S'),
    MapEntry('Sun', 'Su'),
  ];

  late bool _isFreeVolunteer;
  late TextEditingController _rateController;
  late Set<String> _selectedDays;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _isFreeVolunteer = widget.tutor.hourlyRate <= 0;
    final initialRate = widget.tutor.hourlyRate > 0 ? widget.tutor.hourlyRate.round() : 200;
    _rateController = TextEditingController(text: '$initialRate');
    _selectedDays = widget.tutor.availableDays.isNotEmpty
        ? widget.tutor.availableDays.toSet()
        : {'Mon', 'Wed', 'Fri'};
    final parsed = _parseWindow(widget.tutor.availableWindow);
    _startTime = parsed.$1;
    _endTime = parsed.$2;
  }

  @override
  void dispose() {
    _rateController.dispose();
    super.dispose();
  }

  static (TimeOfDay, TimeOfDay) _parseWindow(String raw) {
    final normalized = raw.replaceAll('–', '-');
    final parts = normalized.split('-').map((s) => s.trim()).toList();
    if (parts.length == 2) {
      final start = _parseTimeOfDay(parts[0]);
      final end = _parseTimeOfDay(parts[1]);
      if (start != null && end != null) {
        return (start, end);
      }
    }
    return (const TimeOfDay(hour: 14, minute: 0), const TimeOfDay(hour: 18, minute: 0));
  }

  static TimeOfDay? _parseTimeOfDay(String input) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(input.trim());
    if (match == null) return null;
    var hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (hour == null || minute == null || hour < 1 || hour > 12 || minute < 0 || minute > 59) {
      return null;
    }
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  static String _formatTime12h(TimeOfDay t) {
    final period = t.hour >= 12 ? 'PM' : 'AM';
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m $period';
  }

  int get _parsedRate => int.tryParse(_rateController.text.trim()) ?? 0;

  void _toggleDay(String day) {
    setState(() {
      if (_selectedDays.contains(day)) {
        if (_selectedDays.length == 1) {
          _validationError = 'Keep at least 1 available day.';
          return;
        }
        _selectedDays.remove(day);
      } else {
        _selectedDays.add(day);
      }
      _validationError = null;
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
      _validationError = null;
    });
  }

  void _handleSave() {
    final startMinutes = _startTime.hour * 60 + _startTime.minute;
    final endMinutes = _endTime.hour * 60 + _endTime.minute;
    if (endMinutes - startMinutes < 60) {
      setState(() => _validationError = 'Window must be at least 1 hour.');
      return;
    }

    final finalRate = _isFreeVolunteer ? 0.0 : _parsedRate.toDouble();
    if (!_isFreeVolunteer && finalRate <= 0) {
      setState(() => _validationError = 'Enter a positive hourly rate or switch to Free Volunteer.');
      return;
    }

    final orderedDays = _weekDays
        .map((e) => e.key)
        .where(_selectedDays.contains)
        .toList();
    final window = '${_formatTime12h(_startTime)} - ${_formatTime12h(_endTime)}';

    widget.onSave(
      hourlyRate: finalRate,
      availableDays: orderedDays,
      availableWindow: window,
      supportedDurations: const [60],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final innerBg = isDark ? AppColors.darkCardBg : Colors.white;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;

    final feePct = widget.platformFeePercent.clamp(0.0, 50.0);
    final rate = _parsedRate.clamp(0, 100000);
    final netEarnings = (rate * (100 - feePct) / 100).round();
    final platformCut = rate - netEarnings;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Set your hourly rate, available days & time window (1 hr/session)',
          style: AppTypography.bodySmall.copyWith(color: mutedText, fontSize: 12),
        ),
        const SizedBox(height: 14),

        // Pricing container
        Container(
          padding: const EdgeInsets.all(14),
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
                  Flexible(
                    child: Text(
                      'Hourly Rate (₱)',
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 13,
                        color: primaryText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    key: const Key('customize_free_toggle_btn'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() {
                      _isFreeVolunteer = !_isFreeVolunteer;
                      _validationError = null;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _isFreeVolunteer
                            ? AppColors.emerald.withValues(alpha: isDark ? 0.2 : 0.12)
                            : innerBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _isFreeVolunteer ? AppColors.emerald : borderColor,
                        ),
                      ),
                      child: Text(
                        _isFreeVolunteer ? 'Switch to Paid Tutor' : 'Switch to Free Volunteer',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _isFreeVolunteer
                              ? (isDark ? AppColors.emerald : AppColors.emeraldDark)
                              : primaryText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_isFreeVolunteer)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withValues(alpha: isDark ? 0.18 : 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Free Volunteer (₱0/hr · 0% platform fee)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.emerald : AppColors.emeraldDark,
                    ),
                  ),
                )
              else ...[
                TextField(
                  key: const Key('customize_rate_input'),
                  controller: _rateController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() => _validationError = null),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: primaryText,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: innerBg,
                    hintText: 'e.g. 200',
                    suffixText: '₱ / hr',
                    suffixStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: mutedText,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.blurple, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'You earn ₱$netEarnings/hr (${(100 - feePct).round()}%) · Platform fee ₱$platformCut (${feePct.round()}%)',
                  key: const Key('customize_split_preview'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.emerald : AppColors.emeraldDark,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Available Days (All 7 Days)
        Text(
          'Available Days',
          style: AppTypography.titleMedium.copyWith(fontSize: 13, color: primaryText),
        ),
        const SizedBox(height: 8),
        Row(
          children: _weekDays.map((entry) {
            final isSelected = _selectedDays.contains(entry.key);
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: InkWell(
                  key: Key('customize_day_${entry.key}'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _toggleDay(entry.key),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.blurple : cardBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? AppColors.blurple : borderColor,
                      ),
                    ),
                    child: Text(
                      entry.value,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : mutedText,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Availability Time Window
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'FROM',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: mutedText,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 5),
                  InkWell(
                    key: const Key('customize_start_time_btn'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _pickTime(isStart: true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatTime12h(_startTime),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: primaryText,
                            ),
                          ),
                          Icon(Icons.access_time_rounded, size: 16, color: mutedText),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'UNTIL',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: mutedText,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 5),
                  InkWell(
                    key: const Key('customize_end_time_btn'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _pickTime(isStart: false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatTime12h(_endTime),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: primaryText,
                            ),
                          ),
                          Icon(Icons.access_time_rounded, size: 16, color: mutedText),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (_validationError != null) ...[
          const SizedBox(height: 10),
          Text(
            _validationError!,
            style: const TextStyle(
              color: AppColors.coral,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(height: 18),
        AqentraButton(
          key: const Key('customize_save_btn'),
          label: 'Save Schedule & Pricing ✓',
          variant: ButtonVariant.primary,
          isFullWidth: true,
          onPressed: _handleSave,
        ),
      ],
    );
  }
}
