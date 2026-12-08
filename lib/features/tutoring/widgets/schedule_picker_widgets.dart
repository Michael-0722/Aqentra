import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../state/app_state.dart';

const List<String> _aqWeekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const List<String> _aqMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String formatAqWeekday(DateTime dt) => _aqWeekdays[dt.weekday - 1];

String formatAqShortDate(DateTime dt) => '${_aqMonths[dt.month - 1]} ${dt.day}';

String formatAqTimeOfDay(int totalMinutes) {
  final clamped = totalMinutes.clamp(0, 23 * 60 + 59);
  final h24 = clamped ~/ 60;
  final m = clamped % 60;
  final period = h24 >= 12 ? 'PM' : 'AM';
  final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
  return '$h12:${m.toString().padLeft(2, '0')} $period';
}

String formatAqSessionRange(DateTime startAt, int durationMinutes) {
  final startMins = startAt.hour * 60 + startAt.minute;
  final endMins = startMins + (durationMinutes > 0 ? durationMinutes : 45);
  return '${formatAqTimeOfDay(startMins)} – ${formatAqTimeOfDay(endMins)}';
}

(int, int)? parseAqTimeWindow(String raw) {
  final normalized = raw.replaceAll('–', '-');
  final parts = normalized.split('-').map((s) => s.trim()).toList();
  if (parts.length != 2) return null;
  int? parseOne(String input) {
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
    return hour * 60 + minute;
  }

  final start = parseOne(parts[0]);
  final end = parseOne(parts[1]);
  if (start == null || end == null || end <= start) return null;
  return (start, end);
}

List<(int, int)> computeRemainingOpenRanges({
  required int windowStartMinutes,
  required int windowEndMinutes,
  required List<dynamic> bookedSessions,
  required int minDurationMinutes,
}) {
  if (windowEndMinutes <= windowStartMinutes) return const [];
  final intervals = <(int, int)>[];
  for (final s in bookedSessions) {
    final dt = s.scheduledAt as DateTime;
    final dur = (s.durationMinutes as int) > 0 ? (s.durationMinutes as int) : 45;
    final sStart = dt.hour * 60 + dt.minute;
    final sEnd = sStart + dur;
    if (sEnd > windowStartMinutes && sStart < windowEndMinutes) {
      intervals.add((
        sStart < windowStartMinutes ? windowStartMinutes : sStart,
        sEnd > windowEndMinutes ? windowEndMinutes : sEnd,
      ));
    }
  }
  intervals.sort((a, b) => a.$1.compareTo(b.$1));

  final open = <(int, int)>[];
  var cursor = windowStartMinutes;
  for (final b in intervals) {
    if (b.$1 > cursor && (b.$1 - cursor) >= minDurationMinutes) {
      open.add((cursor, b.$1));
    }
    if (b.$2 > cursor) cursor = b.$2;
  }
  if (windowEndMinutes > cursor && (windowEndMinutes - cursor) >= minDurationMinutes) {
    open.add((cursor, windowEndMinutes));
  }
  return open;
}

class _ScheduleTimelineBar extends StatelessWidget {
  final DateTime selectedDate;
  final List<String> tutorUsualDays;
  final String? tutorAvailableWindow;
  final List<dynamic> dayBooked;
  final int selectedStartMinutes;
  final int durationMinutes;
  final ValueChanged<int> onPickStartMinutes;

  const _ScheduleTimelineBar({
    required this.selectedDate,
    required this.tutorUsualDays,
    required this.tutorAvailableWindow,
    required this.dayBooked,
    required this.selectedStartMinutes,
    required this.durationMinutes,
    required this.onPickStartMinutes,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;

    final dayCode = formatAqWeekday(selectedDate);
    final isUsualDay = tutorUsualDays.isEmpty || tutorUsualDays.contains(dayCode);
    final parsedWindow = tutorAvailableWindow != null
        ? parseAqTimeWindow(tutorAvailableWindow!)
        : null;

    if (!isUsualDay || parsedWindow == null) {
      return Container(
        key: const Key('sched_timeline_bar'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.amber.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'Not a usual day · Usual: ${tutorUsualDays.join(', ')}${tutorAvailableWindow != null ? ' ($tutorAvailableWindow)' : ''}',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.amber : AppColors.amberDark,
          ),
        ),
      );
    }

    final winStart = parsedWindow.$1;
    final winEnd = parsedWindow.$2;
    final span = (winEnd - winStart).toDouble();
    final openRanges = computeRemainingOpenRanges(
      windowStartMinutes: winStart,
      windowEndMinutes: winEnd,
      bookedSessions: dayBooked,
      minDurationMinutes: durationMinutes,
    );

    final selEnd = selectedStartMinutes + durationMinutes;
    final showSel = selEnd > winStart && selectedStartMinutes < winEnd;

    return Column(
      key: const Key('sched_timeline_bar'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              formatAqTimeOfDay(winStart),
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: mutedText),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LegendDot(color: AppColors.emerald, label: 'Open', mutedText: mutedText),
                const SizedBox(width: 8),
                _LegendDot(color: AppColors.coral, label: 'Taken', mutedText: mutedText),
                const SizedBox(width: 8),
                _LegendDot(color: AppColors.blurple, label: 'Yours', mutedText: mutedText),
              ],
            ),
            Text(
              formatAqTimeOfDay(winEnd),
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: mutedText),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            double xFor(int mins) => (((mins - winStart) / span).clamp(0.0, 1.0)) * w;
            return SizedBox(
              height: 12,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: 10,
                    margin: const EdgeInsets.symmetric(vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.emerald.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  for (final b in dayBooked)
                    if (((b.scheduledAt as DateTime).hour * 60 + (b.scheduledAt as DateTime).minute) < winEnd &&
                        ((b.scheduledAt as DateTime).hour * 60 + (b.scheduledAt as DateTime).minute + (b.durationMinutes as int)) > winStart)
                      Positioned(
                        left: xFor(((b.scheduledAt as DateTime).hour * 60 + (b.scheduledAt as DateTime).minute).clamp(winStart, winEnd)),
                        width: (xFor((((b.scheduledAt as DateTime).hour * 60 + (b.scheduledAt as DateTime).minute) + (b.durationMinutes as int)).clamp(winStart, winEnd)) -
                                xFor(((b.scheduledAt as DateTime).hour * 60 + (b.scheduledAt as DateTime).minute).clamp(winStart, winEnd)))
                            .clamp(4.0, w),
                        top: 1,
                        bottom: 1,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.coral,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                  if (showSel)
                    Positioned(
                      left: xFor(selectedStartMinutes.clamp(winStart, winEnd)),
                      width: (xFor(selEnd.clamp(winStart, winEnd)) -
                              xFor(selectedStartMinutes.clamp(winStart, winEnd)))
                          .clamp(6.0, w),
                      top: 0,
                      bottom: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.blurple,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        if (openRanges.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Open:',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: mutedText),
              ),
              for (final r in openRanges)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onPickStartMinutes(r.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: canvasBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: borderColor),
                    ),
                    child: Text(
                      '${formatAqTimeOfDay(r.$1)} – ${formatAqTimeOfDay(r.$2)}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final Color mutedText;

  const _LegendDot({
    required this.color,
    required this.label,
    required this.mutedText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: mutedText),
        ),
      ],
    );
  }
}

bool isOutsideTutorSchedule({
  required DateTime startAt,
  required int durationMinutes,
  required List<String> tutorUsualDays,
  required String? tutorAvailableWindow,
}) {
  if (tutorUsualDays.isNotEmpty && !tutorUsualDays.contains(formatAqWeekday(startAt))) {
    return true;
  }
  if (tutorAvailableWindow != null && tutorAvailableWindow.trim().isNotEmpty) {
    final window = parseAqTimeWindow(tutorAvailableWindow);
    if (window != null) {
      final startMins = startAt.hour * 60 + startAt.minute;
      final endMins = startMins + (durationMinutes > 0 ? durationMinutes : 45);
      if (startMins < window.$1 || endMins > window.$2) {
        return true;
      }
    }
  }
  return false;
}

List<DateTime> buildUpcomingScheduleDays({
  int count = 4,
  List<String> tutorUsualDays = const [],
  String? tutorAvailableWindow,
  int minDurationMinutes = 30,
}) {
  final now = DateTime.now();
  final parsedWindow = tutorAvailableWindow != null
      ? parseAqTimeWindow(tutorAvailableWindow)
      : null;
  final nowRounded = ((now.hour * 60 + now.minute + 14) ~/ 15) * 15;
  final todayExpired = parsedWindow != null && (parsedWindow.$2 - nowRounded) < minDurationMinutes;

  final result = <DateTime>[];
  for (var i = todayExpired ? 1 : 0; i < 21 && result.length < count; i++) {
    final d = now.add(Duration(days: i));
    final dayOnly = DateTime(d.year, d.month, d.day);
    if (tutorUsualDays.isEmpty || tutorUsualDays.contains(formatAqWeekday(dayOnly))) {
      result.add(dayOnly);
    }
  }
  if (result.isEmpty) {
    return List.generate(count, (i) {
      final d = now.add(Duration(days: i + (todayExpired ? 1 : 0)));
      return DateTime(d.year, d.month, d.day);
    });
  }
  return result;
}

int effectiveWindowStartForDate({
  required DateTime date,
  required int windowStartMinutes,
}) {
  final now = DateTime.now();
  final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
  if (!isToday) return windowStartMinutes;
  final nextQuarterHour = ((now.hour * 60 + now.minute + 14) ~/ 15) * 15;
  return nextQuarterHour > windowStartMinutes ? nextQuarterHour : windowStartMinutes;
}

class HourlyScheduleSlot {
  final int startMinutes;
  final int endMinutes;
  final bool isTaken;
  final bool isPast;

  const HourlyScheduleSlot({
    required this.startMinutes,
    required this.endMinutes,
    required this.isTaken,
    required this.isPast,
  });

  bool get isAvailable => !isTaken && !isPast;
}

List<HourlyScheduleSlot> buildHourlyScheduleSlots({
  required DateTime date,
  required int windowStartMinutes,
  required int windowEndMinutes,
  required List<dynamic> bookedSessions,
}) {
  if (windowEndMinutes - windowStartMinutes < 60) return const [];
  final now = DateTime.now();
  final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
  final nowMinutes = now.hour * 60 + now.minute;

  final slots = <HourlyScheduleSlot>[];
  for (var t = windowStartMinutes; t + 60 <= windowEndMinutes; t += 60) {
    final slotEnd = t + 60;
    final isPast = isToday && t <= nowMinutes;
    var isTaken = false;
    for (final b in bookedSessions) {
      final dt = b.scheduledAt as DateTime;
      final dur = (b.durationMinutes as int) > 0 ? (b.durationMinutes as int) : 60;
      final bStart = dt.hour * 60 + dt.minute;
      final bEnd = bStart + dur;
      if (t < bEnd && slotEnd > bStart) {
        isTaken = true;
        break;
      }
    }
    slots.add(
      HourlyScheduleSlot(
        startMinutes: t,
        endMinutes: slotEnd,
        isTaken: isTaken,
        isPast: isPast,
      ),
    );
  }
  return slots;
}

class TutorHourlySlotList extends StatelessWidget {
  final List<HourlyScheduleSlot> slots;
  final int selectedStartMinutes;
  final ValueChanged<int> onSelectStartMinutes;

  const TutorHourlySlotList({
    super.key,
    required this.slots,
    required this.selectedStartMinutes,
    required this.onSelectStartMinutes,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCardBg : Colors.white;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final emeraldText = isDark ? AppColors.emerald : AppColors.emeraldDark;

    if (slots.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Text(
          'No 1-hour slots available in this window.',
          style: TextStyle(fontSize: 12, color: mutedText),
        ),
      );
    }

    return Column(
      key: const Key('tutor_hourly_slot_list'),
      children: [
        for (var i = 0; i < slots.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _buildSlotCard(
            slot: slots[i],
            index: i,
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            primaryText: primaryText,
            mutedText: mutedText,
            emeraldText: emeraldText,
          ),
        ],
      ],
    );
  }

  Widget _buildSlotCard({
    required HourlyScheduleSlot slot,
    required int index,
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
    required Color emeraldText,
  }) {
    final isSelected = slot.isAvailable && selectedStartMinutes == slot.startMinutes;

    return InkWell(
      key: Key('hourly_slot_$index'),
      borderRadius: BorderRadius.circular(14),
      onTap: slot.isAvailable ? () => onSelectStartMinutes(slot.startMinutes) : null,
      child: Opacity(
        opacity: slot.isAvailable ? 1.0 : 0.5,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: !slot.isAvailable
                ? Colors.transparent
                : (isSelected ? AppColors.blurple.withValues(alpha: isDark ? 0.16 : 0.08) : cardBg),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppColors.blurple : borderColor,
              width: isSelected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatAqTimeOfDay(slot.startMinutes)} – ${formatAqTimeOfDay(slot.endMinutes)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                        decoration: !slot.isAvailable ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      slot.isTaken
                          ? 'Taken'
                          : (slot.isPast
                              ? 'Passed'
                              : (isSelected ? 'Selected · 1 hr' : 'Open · 1 hr')),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: slot.isTaken
                            ? AppColors.coral
                            : (slot.isPast
                                ? mutedText
                                : (isSelected ? AppColors.blurple : emeraldText)),
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.blurple,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: const Text(
                    '✓',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DayAgendaBlock {
  final int startMinutes;
  final int endMinutes;
  final bool isTaken;

  const DayAgendaBlock({
    required this.startMinutes,
    required this.endMinutes,
    required this.isTaken,
  });

  int get lengthMinutes => endMinutes - startMinutes;
}

List<DayAgendaBlock> buildDayAgendaBlocks({
  required int windowStartMinutes,
  required int windowEndMinutes,
  required List<dynamic> bookedSessions,
}) {
  if (windowEndMinutes <= windowStartMinutes) return const [];
  final intervals = <(int, int)>[];
  for (final s in bookedSessions) {
    final dt = s.scheduledAt as DateTime;
    final dur = (s.durationMinutes as int) > 0 ? (s.durationMinutes as int) : 45;
    final sStart = dt.hour * 60 + dt.minute;
    final sEnd = sStart + dur;
    if (sEnd > windowStartMinutes && sStart < windowEndMinutes) {
      intervals.add((
        sStart < windowStartMinutes ? windowStartMinutes : sStart,
        sEnd > windowEndMinutes ? windowEndMinutes : sEnd,
      ));
    }
  }
  intervals.sort((a, b) => a.$1.compareTo(b.$1));

  // Merge overlapping taken intervals
  final merged = <(int, int)>[];
  for (final iv in intervals) {
    if (merged.isEmpty || iv.$1 > merged.last.$2) {
      merged.add(iv);
    } else if (iv.$2 > merged.last.$2) {
      merged[merged.length - 1] = (merged.last.$1, iv.$2);
    }
  }

  final blocks = <DayAgendaBlock>[];
  var cursor = windowStartMinutes;
  for (final taken in merged) {
    if (taken.$1 > cursor) {
      blocks.add(DayAgendaBlock(startMinutes: cursor, endMinutes: taken.$1, isTaken: false));
    }
    blocks.add(DayAgendaBlock(startMinutes: taken.$1, endMinutes: taken.$2, isTaken: true));
    if (taken.$2 > cursor) cursor = taken.$2;
  }
  if (windowEndMinutes > cursor) {
    blocks.add(DayAgendaBlock(startMinutes: cursor, endMinutes: windowEndMinutes, isTaken: false));
  }
  return blocks;
}

class TutorDayAgendaBlocks extends StatelessWidget {
  final List<DayAgendaBlock> blocks;
  final int selectedStartMinutes;
  final int durationMinutes;
  final ValueChanged<int> onSelectStartMinutes;

  const TutorDayAgendaBlocks({
    super.key,
    required this.blocks,
    required this.selectedStartMinutes,
    required this.durationMinutes,
    required this.onSelectStartMinutes,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCardBg : Colors.white;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final emeraldText = isDark ? AppColors.emerald : AppColors.emeraldDark;

    if (blocks.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Text(
          'No scheduled window set for this day.',
          style: TextStyle(fontSize: 12, color: mutedText),
        ),
      );
    }

    return Column(
      key: const Key('tutor_day_agenda_blocks'),
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _buildBlockTile(
            block: blocks[i],
            index: i,
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            primaryText: primaryText,
            mutedText: mutedText,
            emeraldText: emeraldText,
          ),
        ],
      ],
    );
  }

  Widget _buildBlockTile({
    required DayAgendaBlock block,
    required int index,
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
    required Color emeraldText,
  }) {
    final fits = !block.isTaken && block.lengthMinutes >= durationMinutes;
    final isSelected = fits &&
        selectedStartMinutes >= block.startMinutes &&
        selectedStartMinutes + durationMinutes <= block.endMinutes;
    final canNudgeBack = isSelected && (selectedStartMinutes - 15) >= block.startMinutes;
    final canNudgeForward =
        isSelected && (selectedStartMinutes + 15 + durationMinutes) <= block.endMinutes;

    return InkWell(
      key: Key('agenda_block_$index'),
      borderRadius: BorderRadius.circular(14),
      onTap: fits ? () => onSelectStartMinutes(block.startMinutes) : null,
      child: Opacity(
        opacity: fits ? 1.0 : 0.52,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: block.isTaken
                ? Colors.transparent
                : (isSelected ? AppColors.blurple.withValues(alpha: isDark ? 0.16 : 0.08) : cardBg),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppColors.blurple : borderColor,
              width: isSelected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatAqTimeOfDay(block.startMinutes)} – ${formatAqTimeOfDay(block.endMinutes)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                        decoration: block.isTaken ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      block.isTaken
                          ? 'Taken'
                          : (!fits
                              ? 'Too short (${block.lengthMinutes}m left)'
                              : (isSelected
                                  ? 'Selected: ${formatAqTimeOfDay(selectedStartMinutes)} – ${formatAqTimeOfDay(selectedStartMinutes + durationMinutes)}'
                                  : 'Open · Tap to use')),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: block.isTaken
                            ? AppColors.coral
                            : (!fits
                                ? mutedText
                                : (isSelected ? AppColors.blurple : emeraldText)),
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected && (canNudgeBack || canNudgeForward)) ...[
                _NudgeButton(
                  label: '-15m',
                  enabled: canNudgeBack,
                  onTap: () => onSelectStartMinutes(selectedStartMinutes - 15),
                ),
                const SizedBox(width: 4),
                _NudgeButton(
                  label: '+15m',
                  enabled: canNudgeForward,
                  onTap: () => onSelectStartMinutes(selectedStartMinutes + 15),
                ),
                const SizedBox(width: 6),
              ],
              if (isSelected)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.blurple,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: const Text(
                    '✓',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NudgeButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _NudgeButton({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: enabled
              ? AppColors.blurple.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: enabled ? AppColors.blurple : AppColors.slate.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

class AqentraDateStrip extends StatelessWidget {
  final List<DateTime> dates;
  final DateTime selectedDate;
  final List<String> tutorUsualDays;
  final ValueChanged<DateTime> onSelect;

  const AqentraDateStrip({
    super.key,
    required this.dates,
    required this.selectedDate,
    required this.tutorUsualDays,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;

    return Row(
      children: [
        for (var i = 0; i < dates.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _DateStripCard(
              date: dates[i],
              isSelected: dates[i].year == selectedDate.year &&
                  dates[i].month == selectedDate.month &&
                  dates[i].day == selectedDate.day,
              isUsualDay: tutorUsualDays.contains(formatAqWeekday(dates[i])),
              canvasBg: canvasBg,
              borderColor: borderColor,
              primaryText: primaryText,
              onTap: () => onSelect(dates[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _DateStripCard extends StatelessWidget {
  final DateTime date;
  final bool isSelected;
  final bool isUsualDay;
  final Color canvasBg;
  final Color borderColor;
  final Color primaryText;
  final VoidCallback onTap;

  const _DateStripCard({
    required this.date,
    required this.isSelected,
    required this.isUsualDay,
    required this.canvasBg,
    required this.borderColor,
    required this.primaryText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dayCode = formatAqWeekday(date);
    return InkWell(
      key: Key('sched_day_$dayCode'),
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.blurple : canvasBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.blurple : borderColor,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              dayCode.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.9)
                    : primaryText.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              formatAqShortDate(date),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: isSelected ? Colors.white : primaryText,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isUsualDay
                    ? (isSelected ? Colors.white : AppColors.emerald)
                    : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<DateTime?> showAqentraHourlyRescheduleDialog({
  required BuildContext context,
  required AppState appState,
  required String tutorId,
  required DateTime initialDate,
  required int initialStartMinutes,
  List<String> tutorUsualDays = const [],
  String? tutorAvailableWindow,
  String? excludeSessionId,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (ctx) => _AqentraHourlyRescheduleDialog(
      appState: appState,
      tutorId: tutorId,
      initialDate: initialDate,
      initialStartMinutes: initialStartMinutes,
      tutorUsualDays: tutorUsualDays,
      tutorAvailableWindow: tutorAvailableWindow,
      excludeSessionId: excludeSessionId,
    ),
  );
}

class _AqentraHourlyRescheduleDialog extends StatefulWidget {
  final AppState appState;
  final String tutorId;
  final DateTime initialDate;
  final int initialStartMinutes;
  final List<String> tutorUsualDays;
  final String? tutorAvailableWindow;
  final String? excludeSessionId;

  const _AqentraHourlyRescheduleDialog({
    required this.appState,
    required this.tutorId,
    required this.initialDate,
    required this.initialStartMinutes,
    required this.tutorUsualDays,
    this.tutorAvailableWindow,
    this.excludeSessionId,
  });

  @override
  State<_AqentraHourlyRescheduleDialog> createState() =>
      _AqentraHourlyRescheduleDialogState();
}

class _AqentraHourlyRescheduleDialogState extends State<_AqentraHourlyRescheduleDialog> {
  late List<DateTime> _days;
  late DateTime _selectedDate;
  late int _startMinutes;

  @override
  void initState() {
    super.initState();
    _days = buildUpcomingScheduleDays(
      count: 3,
      tutorUsualDays: widget.tutorUsualDays,
      tutorAvailableWindow: widget.tutorAvailableWindow,
      minDurationMinutes: 60,
    );
    _selectedDate = _days.first;
    final parsed = widget.tutorAvailableWindow != null
        ? parseAqTimeWindow(widget.tutorAvailableWindow!)
        : null;
    _startMinutes = parsed?.$1 ?? widget.initialStartMinutes;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;

    final parsed = widget.tutorAvailableWindow != null
        ? parseAqTimeWindow(widget.tutorAvailableWindow!)
        : null;
    final winStart = parsed?.$1 ?? 9 * 60;
    final winEnd = parsed?.$2 ?? 18 * 60;
    final dayBooked = widget.appState.acceptedSessionsForTutorOnDate(
      widget.tutorId,
      _selectedDate,
      excludeSessionId: widget.excludeSessionId,
    );
    final slots = buildHourlyScheduleSlots(
      date: _selectedDate,
      windowStartMinutes: winStart,
      windowEndMinutes: winEnd,
      bookedSessions: dayBooked,
    );
    if (!slots.any((s) => s.isAvailable && s.startMinutes == _startMinutes)) {
      for (final s in slots) {
        if (s.isAvailable) {
          _startMinutes = s.startMinutes;
          break;
        }
      }
    }
    final hasAnyOpen = slots.any((s) => s.isAvailable);
    final candidate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _startMinutes ~/ 60,
      _startMinutes % 60,
    );

    return Dialog(
      backgroundColor: cardBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Change 1-Hour Slot',
                    style: AppTypography.titleMedium.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: primaryText,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancel',
                      style: TextStyle(color: mutedText, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AqentraDateStrip(
                dates: _days,
                selectedDate: _selectedDate,
                tutorUsualDays: widget.tutorUsualDays,
                onSelect: (d) => setState(() => _selectedDate = d),
              ),
              const SizedBox(height: 12),
              TutorHourlySlotList(
                slots: slots,
                selectedStartMinutes: _startMinutes,
                onSelectStartMinutes: (mins) => setState(() => _startMinutes = mins),
              ),
              const SizedBox(height: 14),
              FilledButton(
                key: const Key('clock_confirm_btn'),
                onPressed: hasAnyOpen ? () => Navigator.of(context).pop(candidate) : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blurple,
                  disabledBackgroundColor: AppColors.slate,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  hasAnyOpen ? 'Confirm Time ✓' : 'No Open Slots',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<DateTime?> showAqentraTimePickerDialog({
  required BuildContext context,
  required AppState appState,
  required String tutorId,
  required DateTime initialDate,
  required int initialStartMinutes,
  required int durationMinutes,
  List<String> tutorUsualDays = const [],
  String? tutorAvailableWindow,
  bool allowDateSwitch = false,
  String? excludeSessionId,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (ctx) => _AqentraClockPickerDialog(
      appState: appState,
      tutorId: tutorId,
      initialDate: initialDate,
      initialStartMinutes: initialStartMinutes,
      durationMinutes: durationMinutes,
      tutorUsualDays: tutorUsualDays,
      tutorAvailableWindow: tutorAvailableWindow,
      allowDateSwitch: allowDateSwitch,
      excludeSessionId: excludeSessionId,
    ),
  );
}

class _AqentraClockPickerDialog extends StatefulWidget {
  final AppState appState;
  final String tutorId;
  final DateTime initialDate;
  final int initialStartMinutes;
  final int durationMinutes;
  final List<String> tutorUsualDays;
  final String? tutorAvailableWindow;
  final bool allowDateSwitch;
  final String? excludeSessionId;

  const _AqentraClockPickerDialog({
    required this.appState,
    required this.tutorId,
    required this.initialDate,
    required this.initialStartMinutes,
    required this.durationMinutes,
    required this.tutorUsualDays,
    this.tutorAvailableWindow,
    required this.allowDateSwitch,
    this.excludeSessionId,
  });

  @override
  State<_AqentraClockPickerDialog> createState() => _AqentraClockPickerDialogState();
}

class _AqentraClockPickerDialogState extends State<_AqentraClockPickerDialog> {
  late DateTime _selectedDate;
  late int _hour12;
  late int _minute;
  late String _period;
  late List<DateTime> _upcomingDays;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    _upcomingDays = buildUpcomingScheduleDays();
    final hasInitial = _upcomingDays.any(
      (d) => d.year == _selectedDate.year && d.month == _selectedDate.month && d.day == _selectedDate.day,
    );
    if (!hasInitial) {
      _upcomingDays = [_selectedDate, ..._upcomingDays.take(3)];
    }

    final h24 = (widget.initialStartMinutes ~/ 60) % 24;
    _period = h24 >= 12 ? 'PM' : 'AM';
    _hour12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
    final rawMin = widget.initialStartMinutes % 60;
    const validMins = [0, 15, 30, 45];
    _minute = validMins.reduce((a, b) => (rawMin - a).abs() <= (rawMin - b).abs() ? a : b);
  }

  int get _totalMinutes {
    var h24 = _hour12 % 12;
    if (_period == 'PM') h24 += 12;
    return h24 * 60 + _minute;
  }

  DateTime get _candidateStart => DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _totalMinutes ~/ 60,
        _totalMinutes % 60,
      );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final canvasBg = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;

    final startAt = _candidateStart;
    final endMins = _totalMinutes + widget.durationMinutes;
    final conflict = widget.appState.findTutorScheduleConflict(
      widget.tutorId,
      startAt,
      widget.durationMinutes,
      excludeSessionId: widget.excludeSessionId,
    );
    final dayBooked = widget.appState.acceptedSessionsForTutorOnDate(
      widget.tutorId,
      _selectedDate,
      excludeSessionId: widget.excludeSessionId,
    );
    final dayCode = formatAqWeekday(_selectedDate);
    final outsideUsual = isOutsideTutorSchedule(
      startAt: startAt,
      durationMinutes: widget.durationMinutes,
      tutorUsualDays: widget.tutorUsualDays,
      tutorAvailableWindow: widget.tutorAvailableWindow,
    );

    return Dialog(
      backgroundColor: cardBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pick Start Time',
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: primaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$dayCode, ${formatAqShortDate(_selectedDate)} · ${widget.durationMinutes} min session',
                        style: TextStyle(fontSize: 11.5, color: mutedText, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Cancel', style: TextStyle(color: mutedText, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              if (widget.allowDateSwitch) ...[
                const SizedBox(height: 10),
                AqentraDateStrip(
                  dates: _upcomingDays,
                  selectedDate: _selectedDate,
                  tutorUsualDays: widget.tutorUsualDays,
                  onSelect: (d) => setState(() => _selectedDate = d),
                ),
              ],
              const SizedBox(height: 12),

              // Live Selected Time Readout
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                decoration: BoxDecoration(
                  color: canvasBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: conflict != null ? AppColors.coral : borderColor,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      formatAqTimeOfDay(_totalMinutes),
                      key: const Key('clock_picker_readout'),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ends at ${formatAqTimeOfDay(endMins)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3-Column Clock Selector: Hour | Min | Period
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: _SelectorColumnCard(
                      label: 'HOUR',
                      canvasBg: canvasBg,
                      borderColor: borderColor,
                      mutedText: mutedText,
                      child: GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 4,
                        childAspectRatio: 1.5,
                        children: [
                          for (var h = 1; h <= 12; h++)
                            _TimePillButton(
                              key: Key('clock_hour_$h'),
                              label: '$h',
                              isSelected: _hour12 == h,
                              primaryText: primaryText,
                              onTap: () => setState(() => _hour12 = h),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: _SelectorColumnCard(
                      label: 'MIN',
                      canvasBg: canvasBg,
                      borderColor: borderColor,
                      mutedText: mutedText,
                      child: Column(
                        children: [
                          for (final m in const [0, 15, 30, 45]) ...[
                            if (m > 0) const SizedBox(height: 4),
                            SizedBox(
                              width: double.infinity,
                              child: _TimePillButton(
                                key: Key('clock_min_$m'),
                                label: ':${m.toString().padLeft(2, '0')}',
                                isSelected: _minute == m,
                                primaryText: primaryText,
                                onTap: () => setState(() => _minute = m),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: _SelectorColumnCard(
                      label: 'PERIOD',
                      canvasBg: canvasBg,
                      borderColor: borderColor,
                      mutedText: mutedText,
                      child: Column(
                        children: [
                          for (final p in const ['AM', 'PM']) ...[
                            if (p == 'PM') const SizedBox(height: 6),
                            SizedBox(
                              width: double.infinity,
                              child: _TimePillButton(
                                key: Key('clock_period_$p'),
                                label: p,
                                isSelected: _period == p,
                                primaryText: primaryText,
                                verticalPadding: 10,
                                onTap: () => setState(() => _period = p),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),
              _ScheduleTimelineBar(
                selectedDate: _selectedDate,
                tutorUsualDays: widget.tutorUsualDays,
                tutorAvailableWindow: widget.tutorAvailableWindow,
                dayBooked: dayBooked,
                selectedStartMinutes: _totalMinutes,
                durationMinutes: widget.durationMinutes,
                onPickStartMinutes: (mins) {
                  setState(() {
                    final h24 = (mins ~/ 60) % 24;
                    _period = h24 >= 12 ? 'PM' : 'AM';
                    _hour12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
                    _minute = mins % 60;
                  });
                },
              ),

              if (conflict != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.coral.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '⚠ Overlaps ${conflict.studentName} (${formatAqSessionRange(conflict.scheduledAt, conflict.durationMinutes)})',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.coral,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ] else if (outsideUsual) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Outside tutor\'s usual schedule (${widget.tutorUsualDays.join(', ')}${widget.tutorAvailableWindow != null ? ' · ${widget.tutorAvailableWindow}' : ''}).',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? AppColors.amber : AppColors.amberDark,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),
              FilledButton(
                key: const Key('clock_confirm_btn'),
                onPressed: conflict != null ? null : () => Navigator.of(context).pop(startAt),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blurple,
                  disabledBackgroundColor: AppColors.slate,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  conflict != null ? 'Time Unavailable' : 'Confirm Time ✓',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectorColumnCard extends StatelessWidget {
  final String label;
  final Color canvasBg;
  final Color borderColor;
  final Color mutedText;
  final Widget child;

  const _SelectorColumnCard({
    required this.label,
    required this.canvasBg,
    required this.borderColor,
    required this.mutedText,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: canvasBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: mutedText,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

class _TimePillButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color primaryText;
  final double verticalPadding;
  final VoidCallback onTap;

  const _TimePillButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.primaryText,
    this.verticalPadding = 6,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(vertical: verticalPadding),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.blurple : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: isSelected ? Colors.white : primaryText,
          ),
        ),
      ),
    );
  }
}
