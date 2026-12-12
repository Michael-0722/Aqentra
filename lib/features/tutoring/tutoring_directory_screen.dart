import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/academic_catalog.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_app_bar.dart';
import '../../core/widgets/aqentra_avatar.dart';
import '../../core/widgets/aqentra_bottom_nav.dart';
import '../../core/widgets/aqentra_bottom_sheet.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/aqentra_text_field.dart';
import '../../core/widgets/network_status_widgets.dart';
import '../../core/widgets/question_image_gallery.dart';
import '../../core/widgets/searchable_subject_picker.dart';
import '../../core/widgets/star_rating_row.dart';
import '../../core/widgets/status_pill.dart';
import '../../core/widgets/subject_pill.dart';
import '../../models/person_model.dart';
import '../../models/tutoring_model.dart';
import '../../state/app_state.dart';
import '../home/widgets/campus_shop_sheet.dart';
import '../home/widgets/top_up_dialog.dart';
import 'widgets/customize_schedule_sheet.dart';
import 'widgets/schedule_picker_widgets.dart';
import 'widgets/tutor_card.dart';

class TutoringDirectoryScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;
  final void Function(Person tutor)? onRequestTutor;
  final int? initialSegmentIndex; // 0 = Find Tutors, 1 = My Tutor Desk

  const TutoringDirectoryScreen({
    super.key,
    this.onNavigate,
    this.onRequestTutor,
    this.initialSegmentIndex,
  });

  @override
  State<TutoringDirectoryScreen> createState() => _TutoringDirectoryScreenState();
}

class _TutoringDirectoryScreenState extends State<TutoringDirectoryScreen> {
  static const int _tutorPageSize = 10;
  String _selectedSubject = 'All';
  bool _onlineOnly = false;
  bool _freeOnly = false;
  String _sortBy = 'Online First';
  int _visibleTutorCount = _tutorPageSize;
  String _searchQuery = '';
  int? _activeSegment;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _activeSegment = widget.initialSegmentIndex;
  }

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
        _navigateTo('/feed');
        break;
      case 2:
        // already on tutors
        break;
      case 3:
        _navigateTo('/messages');
        break;
    }
  }

  void _openRequestSheet(Person tutor) {
    if (widget.onRequestTutor != null) {
      widget.onRequestTutor!(tutor);
      return;
    }

    showAqentraBottomSheet(
      context: context,
      title: 'Request Tutoring with ${tutor.displayName}',
      child: RequestTutoringSheetContent(
        tutor: tutor,
        onSubmit: (subject, desc, durationMinutes, scheduledAt, isFlexible, paymentMethod) {
          final appState = AqentraScope.of(context);
          final ok = appState.requestTutoring(
            tutorId: tutor.id,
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
                  '🎉 Tutoring request sent to ${tutor.displayName}!',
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

  Future<void> _openWithdrawDialog(AppState appState, Person user) async {
    final controller = TextEditingController(
      text: user.withdrawableBalance >= 100
          ? '${user.withdrawableBalance.floor()}'
          : '',
    );
    var selectedAccount = 'GCash';
    String? payoutQrUrl;
    String? qrFileName;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
          final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
          return AlertDialog(
            backgroundColor: isDark ? AppColors.darkCardBg : AppColors.cardBg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Withdraw Earnings',
              style: AppTypography.titleMedium.copyWith(color: primaryText, fontWeight: FontWeight.w800),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Earned Tutoring Balance: ₱${user.withdrawableBalance.toStringAsFixed(2)} (Min ₱100)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: mutedText),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('withdraw_amount_input'),
                  controller: controller,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: TextStyle(color: primaryText, fontWeight: FontWeight.w700),
                  decoration: const InputDecoration(
                    labelText: 'Amount (₱)',
                    hintText: 'e.g. 150',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedAccount,
                  decoration: const InputDecoration(labelText: 'Payout Account'),
                  items: const [
                    DropdownMenuItem(value: 'GCash', child: Text('GCash')),
                    DropdownMenuItem(value: 'Maya', child: Text('Maya')),
                    DropdownMenuItem(value: 'Bank Transfer', child: Text('Bank Transfer')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedAccount = val);
                  },
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: payoutQrUrl != null
                          ? AppColors.emerald.withValues(alpha: 0.5)
                          : AppColors.slateLight,
                    ),
                  ),
                  child: Row(
                    children: [
                      if (payoutQrUrl != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: QuestionImageGallery.buildImageWidget(
                            payoutQrUrl!,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        const Icon(Icons.qr_code_2_rounded, size: 32, color: AppColors.slate),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              qrFileName ?? 'Payout QR Code ($selectedAccount)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: primaryText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              payoutQrUrl != null
                                  ? 'QR attached for admin scan'
                                  : 'Optional: upload QR for faster payout',
                              style: TextStyle(fontSize: 11, color: mutedText),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        key: const Key('withdraw_upload_qr_btn'),
                        onPressed: () async {
                          try {
                            final result = await FilePicker.pickFiles(
                              type: FileType.image,
                            );
                            if (result.isEmpty) return;
                            final file = result.first;
                            final bytes = await file.xFile.readAsBytes();
                            if (bytes.isEmpty) return;
                            if (bytes.length > 5 * 1024 * 1024) {
                              setDialogState(() => error = 'QR image must be 5 MB or smaller.');
                              return;
                            }
                            final ext = (file.extension ?? 'png').toLowerCase();
                            final mime = ext == 'jpg' || ext == 'jpeg' ? 'jpeg' : ext;
                            setDialogState(() {
                              payoutQrUrl = 'data:image/$mime;base64,${base64Encode(bytes)}';
                              qrFileName = file.name;
                              error = null;
                            });
                          } catch (_) {
                            setDialogState(() => error = 'Unable to pick QR image.');
                          }
                        },
                        child: Text(payoutQrUrl != null ? 'Change' : 'Upload QR'),
                      ),
                    ],
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: const TextStyle(color: AppColors.coral, fontSize: 12)),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                key: const Key('withdraw_submit_btn'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.blurple),
                onPressed: () {
                  final amt = double.tryParse(controller.text.trim()) ?? 0;
                  final ok = appState.requestTutorWithdrawal(
                    amt,
                    account: selectedAccount,
                    payoutQrUrl: payoutQrUrl,
                  );
                  if (ok) {
                    Navigator.of(ctx).pop();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Withdrawal of ₱${amt.toStringAsFixed(0)} via $selectedAccount requested!',
                          style: const TextStyle(color: Colors.white),
                        ),
                        backgroundColor: AppColors.emeraldDark,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  } else {
                    setDialogState(() {
                      error = appState.errorMessage ?? 'Invalid withdrawal amount.';
                    });
                  }
                },
                child: const Text('Request Payout'),
              ),
            ],
          );
        },
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final user = appState.currentUser;
    final isVerifiedTutor = user?.isTutor == true;
    final effectiveSegment = isVerifiedTutor ? (_activeSegment ?? 1) : 0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColor = isDark ? AppColors.darkCanvas : AppColors.canvas;
    final cardColor = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryTextColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedTextColor = isDark ? AppColors.darkTextMuted : AppColors.slate;

    final incomingSessions = isVerifiedTutor
        ? (appState.sessions.where((s) => s.tutorId == user!.id).toList()
          ..sort((a, b) {
            int rank(String status) {
              switch (status) {
                case 'pending':
                  return 0;
                case 'accepted':
                  return 1;
                default:
                  return 2;
              }
            }

            final rDiff = rank(a.status).compareTo(rank(b.status));
            return rDiff != 0 ? rDiff : b.scheduledAt.compareTo(a.scheduledAt);
          }))
        : <TutoringSession>[];
    final pendingIncomingCount = incomingSessions.where((s) => s.status == 'pending').length;

    final filteredTutors = appState.tutors.where((t) {
      if (user != null && t.id == user.id) return false;
      final matchesSubject = _selectedSubject == 'All' || t.subjects.contains(_selectedSubject);
      final matchesOnline = !_onlineOnly || t.isOnline;
      final matchesFree = !_freeOnly || t.isFreeVolunteer;
      final matchesQuery = _searchQuery.isEmpty ||
          t.displayName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (t.schoolName?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
          t.subjects.any((s) => s.toLowerCase().contains(_searchQuery.toLowerCase()));
      return matchesSubject && matchesOnline && matchesFree && matchesQuery;
    }).toList();

    filteredTutors.sort((a, b) {
      switch (_sortBy) {
        case 'Top Rated':
          return b.rating.compareTo(a.rating);
        case 'Lowest Rate':
          return a.hourlyRate.compareTo(b.hourlyRate);
        case 'Most Sessions':
          return b.sessionCount.compareTo(a.sessionCount);
        case 'Online First':
        default:
          if (a.isOnline != b.isOnline) return a.isOnline ? -1 : 1;
          return b.rating.compareTo(a.rating);
      }
    });

    return Scaffold(
      backgroundColor: canvasColor,
      appBar: AqentraAppBar(
        title: 'Peer Tutors',
        showMascotPrefix: false,
        coins: appState.coinsBalance,
        onCoinsTap: () => TopUpDialog.show(context),
        onShopTap: () => CampusShopSheet.show(context),
        automaticallyImplyLeading: false,
        showSearch: false,
        unreadNotifications: appState.unreadNotificationCount,
        avatarUrl: user?.avatarUrl,
        userName: user?.displayName ?? 'Campus Student',
        onNotificationTap: () => _navigateTo('/notifications'),
        onAvatarTap: () => _navigateTo('/me'),
      ),
      body: Column(
        children: [
          if (isVerifiedTutor)
            Container(
              key: const Key('tutors_segment_bar'),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: cardColor,
                border: Border(bottom: BorderSide(color: borderColor, width: 1)),
              ),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: canvasColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        key: const Key('tutors_seg_find'),
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _activeSegment = 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: effectiveSegment == 0 ? AppColors.blurple : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Find Tutors',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: effectiveSegment == 0 ? Colors.white : mutedTextColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        key: const Key('tutors_seg_desk'),
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          setState(() => _activeSegment = 1);
                          appState.refresh();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: effectiveSegment == 1 ? AppColors.blurple : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  'My Tutor Desk',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: effectiveSegment == 1 ? Colors.white : mutedTextColor,
                                  ),
                                ),
                              ),
                              if (pendingIncomingCount > 0) ...[
                                const SizedBox(width: 6),
                                Container(
                                  key: const Key('tutors_desk_pending_badge'),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.amber,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$pendingIncomingCount',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.obsidian,
                                      height: 1,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => appState.refresh(),
              color: AppColors.blurple,
              child: effectiveSegment == 1 && user != null
                  ? _buildTutorDeskView(
                      appState: appState,
                      user: user,
                      incomingSessions: incomingSessions,
                      pendingCount: pendingIncomingCount,
                      isDark: isDark,
                      canvasColor: canvasColor,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      primaryTextColor: primaryTextColor,
                      mutedTextColor: mutedTextColor,
                    )
                  : _buildFindTutorsView(
                      appState: appState,
                      user: user,
                      filteredTutors: filteredTutors,
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      primaryTextColor: primaryTextColor,
                      mutedTextColor: mutedTextColor,
                    ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: AqentraBottomNav(
        currentIndex: 2, // Tutors tab
        unreadNotifications: appState.unreadNotificationCount,
        unreadChats: appState.unreadChatCount,
        onTap: _onBottomNavTapped,
        onAskTap: () => _navigateTo('/ask'),
      ),
    );
  }

  Widget _buildTutorDeskView({
    required AppState appState,
    required Person user,
    required List<TutoringSession> incomingSessions,
    required int pendingCount,
    required bool isDark,
    required Color canvasColor,
    required Color cardColor,
    required Color borderColor,
    required Color primaryTextColor,
    required Color mutedTextColor,
  }) {
    final feePct = appState.platformFeePercent.clamp(0.0, 50.0);
    final netPerHr = (user.hourlyRate * (100 - feePct) / 100).round();

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. My Schedule & Pricing Card
                Container(
                  key: const Key('tutor_desk_schedule_card'),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: AppColors.emerald,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'ACTIVE LISTING',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                          color: isDark ? AppColors.emerald : AppColors.emeraldDark,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'My Schedule & Pricing',
                                  style: AppTypography.titleMedium.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: primaryTextColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            key: const Key('tutor_desk_customize_btn'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => CustomizeScheduleSheet.show(context, tutor: user),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: AppColors.blurple.withValues(alpha: isDark ? 0.2 : 0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.blurple.withValues(alpha: 0.35),
                                ),
                              ),
                              child: const Text(
                                'Customize',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.blurple,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: canvasColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: borderColor),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Hourly Rate',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: mutedTextColor,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    user.isFreeVolunteer
                                        ? 'Free volunteer'
                                        : '₱${user.hourlyRate.round()}/hr',
                                    key: const Key('tutor_desk_rate_text'),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: primaryTextColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user.isFreeVolunteer
                                        ? '0% platform fee'
                                        : '₱$netPerHr net (${(100 - feePct).round()}%)',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? AppColors.emerald : AppColors.emeraldDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: canvasColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: borderColor),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Availability',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: mutedTextColor,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    user.availableDays.join(', '),
                                    key: const Key('tutor_desk_days_text'),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: primaryTextColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user.availableWindow,
                                    key: const Key('tutor_desk_window_text'),
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.blurple,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Session length: 1 hr per session',
                        key: const Key('tutor_desk_durations_text'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: mutedTextColor,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 2. Incoming Student Requests (Pending & Accepted only)
                Builder(
                  builder: (_) {
                    final activeRequests = incomingSessions
                        .where((s) => s.status == 'pending' || s.status == 'accepted')
                        .toList();
                    final pastSessions = incomingSessions
                        .where((s) => s.status != 'pending' && s.status != 'accepted')
                        .toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'INCOMING REQUESTS ($pendingCount)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                  color: mutedTextColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Escrow protected',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.blurple,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (activeRequests.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: borderColor),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  size: 32,
                                  color: mutedTextColor.withValues(alpha: 0.6),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'No incoming booking requests yet',
                                  style: AppTypography.titleMedium.copyWith(
                                    fontSize: 14.5,
                                    color: primaryTextColor,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Keep your schedule and hourly rate up to date so UM peers can request a session.',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.bodySmall.copyWith(color: mutedTextColor),
                                ),
                              ],
                            ),
                          )
                        else
                          ...activeRequests.map(
                            (session) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildIncomingRequestCard(
                                appState: appState,
                                session: session,
                                isDark: isDark,
                                canvasColor: canvasColor,
                                cardColor: cardColor,
                                borderColor: borderColor,
                                primaryTextColor: primaryTextColor,
                                mutedTextColor: mutedTextColor,
                              ),
                            ),
                          ),
                        if (pastSessions.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Text(
                            'SESSION HISTORY (${pastSessions.length})',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              color: mutedTextColor,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...pastSessions.map(
                            (session) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildIncomingRequestCard(
                                appState: appState,
                                session: session,
                                isDark: isDark,
                                canvasColor: canvasColor,
                                cardColor: cardColor,
                                borderColor: borderColor,
                                primaryTextColor: primaryTextColor,
                                mutedTextColor: mutedTextColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),

                const SizedBox(height: 16),

                // 3. Dedicated Tutor Earnings & Cash Out Card
                Container(
                  key: const Key('tutor_desk_earnings_card'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.emerald.withValues(alpha: isDark ? 0.16 : 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 20,
                          color: isDark ? AppColors.emerald : AppColors.emeraldDark,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'EARNED PAYOUTS',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                    color: mutedTextColor,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                InkWell(
                                  key: const Key('tutor_desk_refresh_payouts_btn'),
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => appState.refresh(),
                                  child: Icon(
                                    Icons.refresh_rounded,
                                    size: 14,
                                    color: mutedTextColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '₱${user.withdrawableBalance.toStringAsFixed(2)}',
                              style: AppTypography.titleLarge.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: primaryTextColor,
                              ),
                            ),
                            Builder(
                              builder: (ctx) {
                                final pendingAmount = appState.currentUserTransactions
                                    .where((t) => t.type == 'withdrawal' && t.status == 'pending')
                                    .fold<double>(0.0, (sum, t) => sum + t.amount);
                                if (pendingAmount > 0) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      '⏳ ₱${pendingAmount.toStringAsFixed(2)} pending admin approval',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? AppColors.amber : AppColors.amberDark,
                                      ),
                                    ),
                                  );
                                }
                                return Text(
                                  'Min ₱100 · From paid sessions',
                                  style: TextStyle(fontSize: 11, color: mutedTextColor),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Builder(
                        builder: (ctx) {
                          final hasPendingWithdrawal = appState.currentUserTransactions
                              .any((t) => t.type == 'withdrawal' && t.status == 'pending');
                          return FilledButton(
                            key: const Key('tutor_desk_withdraw_btn'),
                            style: FilledButton.styleFrom(
                              backgroundColor: hasPendingWithdrawal
                                  ? AppColors.amberDark
                                  : AppColors.emerald,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => _openWithdrawDialog(appState, user),
                            child: Text(
                              hasPendingWithdrawal ? 'Pending' : 'Cash out',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 3. Student Feedback Summary Card
                Builder(
                  builder: (_) {
                    final reviews = appState.reviewsForTutor(user.id);
                    final latestReview = reviews.isNotEmpty ? reviews.first : null;
                    return Container(
                      key: const Key('tutor_desk_feedback_card'),
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'STUDENT FEEDBACK',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                        color: mutedTextColor,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 8,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          '★ ${user.rating.toStringAsFixed(2)}',
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w900,
                                            color: isDark ? AppColors.amber : AppColors.amberDark,
                                          ),
                                        ),
                                        Text(
                                          'from ${reviews.length} verified review${reviews.length == 1 ? '' : 's'}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: mutedTextColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              InkWell(
                                key: const Key('tutor_desk_view_reviews_btn'),
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _navigateTo('/profile/${user.id}'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.blurple.withValues(alpha: isDark ? 0.2 : 0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Text(
                                    'View profile →',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.blurple,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (latestReview != null)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: canvasColor,
                                borderRadius: BorderRadius.circular(12),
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
                                          '${latestReview.studentName ?? 'UM Student'} · #${latestReview.subject}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: primaryTextColor,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          StarRatingRow(
                                            rating: latestReview.studentRating ?? 5.0,
                                            size: 13,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            (latestReview.studentRating ?? 5.0).toStringAsFixed(1),
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w900,
                                              color: isDark ? AppColors.amber : AppColors.amberDark,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  if (latestReview.reviewComment != null &&
                                      latestReview.reviewComment!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      latestReview.reviewComment!,
                                      style: TextStyle(fontSize: 12, color: mutedTextColor),
                                    ),
                                  ],
                                ],
                              ),
                            )
                          else
                            Text(
                              'Complete tutoring sessions to earn verified student reviews.',
                              style: TextStyle(fontSize: 12, color: mutedTextColor),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIncomingRequestCard({
    required AppState appState,
    required TutoringSession session,
    required bool isDark,
    required Color canvasColor,
    required Color cardColor,
    required Color borderColor,
    required Color primaryTextColor,
    required Color mutedTextColor,
  }) {
    final status = session.status.toLowerCase();
    final isPending = status == 'pending';
    final isAccepted = status == 'accepted';
    final studentName = session.studentName ?? 'UM Student';

    late final String statusLabel;
    late final Color statusColor;
    switch (status) {
      case 'pending':
        statusLabel = 'Pending Approval';
        statusColor = isDark ? AppColors.amber : AppColors.amberDark;
        break;
      case 'accepted':
        statusLabel = 'Confirmed';
        statusColor = isDark ? AppColors.emerald : AppColors.emeraldDark;
        break;
      case 'completed':
        statusLabel = 'Completed';
        statusColor = AppColors.blurple;
        break;
      case 'declined':
        statusLabel = session.isPaid ? 'Declined (Refunded)' : 'Declined';
        statusColor = AppColors.coral;
        break;
      default:
        statusLabel = 'Cancelled';
        statusColor = mutedTextColor;
    }

    final payoutLabel = session.isPaid
        ? '+₱${session.tutorPayout.toStringAsFixed(0)} net (${(100 - session.feePercent).round()}%)'
        : 'Free volunteer';

    return Container(
      key: Key('tutor_req_card_${session.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPending ? AppColors.amber.withValues(alpha: 0.7) : borderColor,
          width: isPending ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StatusPill(
                label: statusLabel,
                color: statusColor,
                backgroundColor: statusColor.withValues(alpha: isDark ? 0.18 : 0.12),
              ),
              Text(
                payoutLabel,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: session.isPaid
                      ? (isDark ? AppColors.emerald : AppColors.emeraldDark)
                      : mutedTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: session.studentId.isNotEmpty
                ? () => _navigateTo('/profile/${session.studentId}')
                : null,
            child: Row(
              children: [
                AqentraAvatar(
                  imageUrl: session.studentAvatar,
                  name: studentName,
                  radius: 20,
                  equippedCosmetic: appState.cosmeticForUser(session.studentId),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        studentName,
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${session.subject} · ${_formatSchedule(session.scheduledAt)} · ${session.durationMinutes} min',
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 12,
                          color: mutedTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: canvasColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              '"${session.description}"',
              style: AppTypography.bodySmall.copyWith(
                fontSize: 12,
                color: mutedTextColor,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (isPending) ...[
            Builder(
              builder: (context) {
                final conflict = appState.findTutorScheduleConflict(
                  session.tutorId,
                  session.scheduledAt,
                  session.durationMinutes,
                  excludeSessionId: session.id,
                );
                final isPastSlot = session.scheduledAt
                    .add(Duration(minutes: session.durationMinutes > 0 ? session.durationMinutes : 60))
                    .isBefore(DateTime.now());
                if (conflict == null && !isPastSlot) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.coral.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      conflict != null
                          ? '⚠ Overlaps ${conflict.studentName}\'s accepted session (${formatAqSessionRange(conflict.scheduledAt, conflict.durationMinutes)})'
                          : '⚠ This requested slot has already passed.',
                      style: const TextStyle(
                        color: AppColors.coral,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              },
            ),
            Row(
              children: [
                Expanded(
                  child: AqentraButton(
                    key: Key('tutor_req_accept_${session.id}'),
                    label: 'Accept',
                    variant: ButtonVariant.primary,
                    isTactile: false,
                    onPressed: () {
                      final ok = appState.acceptTutoringSession(session.id);
                      if (!mounted) return;
                      if (ok) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Booking accepted! $studentName notified.',
                              style: const TextStyle(color: Colors.white),
                            ),
                            backgroundColor: AppColors.emeraldDark,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      } else if (appState.errorMessage != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              appState.errorMessage!,
                              style: const TextStyle(color: Colors.white),
                            ),
                            backgroundColor: AppColors.coral,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AqentraButton(
                    key: Key('tutor_req_decline_${session.id}'),
                    label: session.isPaid ? 'Decline & Refund' : 'Decline',
                    variant: ButtonVariant.secondary,
                    isTactile: false,
                    onPressed: () {
                      final ok = appState.declineOrCancelSession(session.id, declined: true);
                      if (ok && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              session.isPaid
                                  ? 'Declined & refunded ₱${session.totalAmount.toStringAsFixed(0)} escrow.'
                                  : 'Tutoring request declined.',
                              style: const TextStyle(color: Colors.white),
                            ),
                            backgroundColor: AppColors.coral,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ] else if (isAccepted)
            InkWell(
              key: Key('tutor_req_chat_${session.id}'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => _navigateTo('/chat/${session.id}'),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.emerald.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.emerald.withValues(alpha: 0.4)),
                ),
                child: Text(
                  'Open Session Chat →',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.emerald : AppColors.emeraldDark,
                  ),
                ),
              ),
            )
          else
            InkWell(
              key: Key('tutor_req_chat_${session.id}'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => _navigateTo('/chat/${session.id}'),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: canvasColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  'View Session Chat →',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: mutedTextColor,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatSchedule(DateTime dt) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final wd = weekdays[dt.weekday - 1];
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$wd $h:$m $ampm';
  }

  Widget _buildFindTutorsView({
    required AppState appState,
    required Person? user,
    required List<Person> filteredTutors,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color primaryTextColor,
    required Color mutedTextColor,
  }) {
    final showApplyBanner = user != null && !user.isTutor;

    return CustomScrollView(
      slivers: [
        // Search & Filters Header
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showApplyBanner) ...[
                  Container(
                    key: Key(user.isTutorPending
                        ? 'find_tutors_pending_card'
                        : 'find_tutors_apply_card'),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: user.isTutorPending
                          ? AppColors.amber.withValues(alpha: isDark ? 0.16 : 0.12)
                          : AppColors.blurple.withValues(alpha: isDark ? 0.16 : 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: user.isTutorPending
                            ? AppColors.amber.withValues(alpha: 0.4)
                            : AppColors.blurple.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.isTutorPending
                                    ? 'Tutor application under review'
                                    : 'Earn ₱ helping UM peers',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: primaryTextColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.isTutorPending
                                    ? 'Once verified, My Tutor Desk unlocks here.'
                                    : 'Set your own schedule & hourly rate.',
                                style: TextStyle(fontSize: 11.5, color: mutedTextColor),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (user.isTutorPending)
                          const StatusPill(
                            label: 'Pending',
                            color: AppColors.amberDark,
                          )
                        else
                          InkWell(
                            key: const Key('find_tutors_apply_btn'),
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => _navigateTo('/verify-tutor'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.blurple,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'Apply →',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Search Field
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() {
                    _searchQuery = val.trim();
                    _visibleTutorCount = _tutorPageSize;
                  }),
                  style: TextStyle(color: primaryTextColor, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search by tutor name, subject, or school…',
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

                // Filter Row (Subject Horizontal List)
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      SubjectPill(
                        subject: 'All',
                        isSelected: _selectedSubject == 'All',
                        showPrefixHash: false,
                        onTap: () => setState(() {
                          _selectedSubject = 'All';
                          _visibleTutorCount = _tutorPageSize;
                        }),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        key: const Key('tutoring_subject_browse_btn'),
                        onTap: () async {
                          final tutorCustom = AqentraScope.of(context)
                              .tutors
                              .expand((t) => t.subjects);
                          final picked = await SubjectPickerSheet.show(
                            context,
                            title: 'Filter Tutors by Subject',
                            subtitle: 'Search all UM subjects or tutor specialties',
                            selectedSubject: _selectedSubject,
                            extraCustomSubjects: [
                              ...tutorCustom,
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
                            color: cardColor,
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
                            onTap: () => setState(() {
                          _selectedSubject = 'All';
                          _visibleTutorCount = _tutorPageSize;
                        }),
                          ),
                        ),
                      ...AcademicCatalog.mergeWithCustomSubjects([
                        ...AqentraScope.of(context).tutors.expand((t) => t.subjects),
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
                            onTap: () => setState(() {
                              _selectedSubject = subj;
                              _visibleTutorCount = _tutorPageSize;
                            }),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Online Only, Free Volunteer & Sort Row
                Row(
                  children: [
                    FilterChip(
                      selected: _onlineOnly,
                      showCheckmark: false,
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.emerald,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text('Online Now'),
                        ],
                      ),
                      onSelected: (val) => setState(() {
                        _onlineOnly = val;
                        _visibleTutorCount = _tutorPageSize;
                      }),
                      backgroundColor: cardColor,
                      selectedColor: isDark
                          ? AppColors.emerald.withValues(alpha: 0.2)
                          : AppColors.emeraldLight,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _onlineOnly
                            ? (isDark ? AppColors.emerald : AppColors.emeraldDark)
                            : primaryTextColor,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: _onlineOnly ? AppColors.emerald : borderColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      key: const Key('tutors_free_only_chip'),
                      selected: _freeOnly,
                      showCheckmark: false,
                      label: const Text('Free Volunteer'),
                      onSelected: (val) => setState(() {
                        _freeOnly = val;
                        _visibleTutorCount = _tutorPageSize;
                      }),
                      backgroundColor: cardColor,
                      selectedColor: AppColors.blurple.withValues(alpha: isDark ? 0.22 : 0.12),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _freeOnly ? AppColors.blurple : primaryTextColor,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: _freeOnly ? AppColors.blurple : borderColor,
                        ),
                      ),
                    ),
                    const Spacer(),
                    PopupMenuButton<String>(
                      key: const Key('tutors_sort_menu'),
                      initialValue: _sortBy,
                      onSelected: (val) => setState(() {
                        _sortBy = val;
                        _visibleTutorCount = _tutorPageSize;
                      }),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'Online First', child: Text('Online First')),
                        PopupMenuItem(value: 'Top Rated', child: Text('Top Rated')),
                        PopupMenuItem(value: 'Lowest Rate', child: Text('Lowest Rate')),
                        PopupMenuItem(value: 'Most Sessions', child: Text('Most Sessions')),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.sort_rounded, size: 15, color: mutedTextColor),
                            const SizedBox(width: 5),
                            Text(
                              _sortBy,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: primaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Tutors List, Loading, Error, or Empty State
        if (appState.isSyncing && appState.tutors.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: AqentraLoadingStateView(
              label: 'Loading verified peer tutors…',
            ),
          )
        else if (appState.syncError != null && appState.tutors.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: AqentraErrorStateCard(
              title: 'Unable to Load Tutors',
              message: appState.syncError!,
              isOffline: appState.isOffline,
              isRetrying: appState.isSyncing,
              onRetry: () => appState.retryConnection(),
            ),
          )
        else if (filteredTutors.isEmpty)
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
                        color: isDark
                            ? AppColors.blurple.withValues(alpha: 0.2)
                            : AppColors.blurpleLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.school_outlined, size: 44, color: AppColors.blurple),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No peer tutors found',
                      style: AppTypography.titleLarge.copyWith(
                        fontSize: 18,
                        color: primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Try clearing your filters or search keywords.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(color: mutedTextColor),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final visibleTutors = filteredTutors.take(_visibleTutorCount).toList();
                final tutor = visibleTutors[index];
                final reviewCount = AqentraScope.of(context).reviewsForTutor(tutor.id).length;
                return TutorCard(
                  tutor: tutor,
                  reviewCount: reviewCount,
                  onTap: () => _navigateTo('/profile/${tutor.id}'),
                  onRequest: () => _openRequestSheet(tutor),
                );
              },
              childCount: filteredTutors.length < _visibleTutorCount
                  ? filteredTutors.length
                  : _visibleTutorCount,
            ),
          ),
          if (filteredTutors.length > _visibleTutorCount)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: OutlinedButton.icon(
                  key: const Key('tutors_load_more_btn'),
                  onPressed: () => setState(() => _visibleTutorCount += _tutorPageSize),
                  icon: const Icon(Icons.expand_more_rounded, size: 18),
                  label: Text(
                    'Load More Tutors (${filteredTutors.length - _visibleTutorCount} remaining)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.blurple,
                    side: BorderSide(color: AppColors.blurple.withValues(alpha: 0.4)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }
}

class RequestTutoringSheetContent extends StatefulWidget {
  final Person tutor;
  final bool Function(
    String subject,
    String description,
    int durationMinutes,
    DateTime scheduledAt,
    bool isFlexible,
    String paymentMethod,
  ) onSubmit;

  const RequestTutoringSheetContent({
    super.key,
    required this.tutor,
    required this.onSubmit,
  });

  @override
  State<RequestTutoringSheetContent> createState() => _RequestTutoringSheetContentState();
}

class _RequestTutoringSheetContentState extends State<RequestTutoringSheetContent> {
  static const int _sessionDuration = 60;
  String? _selectedSubject;
  late List<DateTime> _upcomingDays;
  late DateTime _selectedDate;
  int _startMinutes = 14 * 60;
  String _paymentMethod = 'GCash';
  final _descController = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.tutor.subjects.isNotEmpty) {
      _selectedSubject = widget.tutor.subjects.first;
    }
    _upcomingDays = buildUpcomingScheduleDays(
      count: 3,
      tutorUsualDays: widget.tutor.availableDays,
      tutorAvailableWindow: widget.tutor.availableWindow,
      minDurationMinutes: _sessionDuration,
    );
    _selectedDate = _upcomingDays.first;
    final parsedWindow = parseAqTimeWindow(widget.tutor.availableWindow);
    _startMinutes = parsedWindow?.$1 ?? 14 * 60;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        AqentraScope.of(context).loadTutorBusySlots(widget.tutor.id);
      }
    });
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  DateTime get _selectedStartDateTime => DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _startMinutes ~/ 60,
        _startMinutes % 60,
      );

  void _snapStartToFirstAvailableSlot(List<HourlyScheduleSlot> slots) {
    final validCurrent = slots.any((s) => s.isAvailable && s.startMinutes == _startMinutes);
    if (!validCurrent) {
      for (final s in slots) {
        if (s.isAvailable) {
          _startMinutes = s.startMinutes;
          break;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final cardBg = isDark ? AppColors.darkCanvas : AppColors.canvas;

    final tutorRate = widget.tutor.hourlyRate;
    final estimatedCost = tutorRate.round();

    final parsedWindow = parseAqTimeWindow(widget.tutor.availableWindow);
    final winStart = parsedWindow?.$1 ?? 14 * 60;
    final winEnd = parsedWindow?.$2 ?? 18 * 60;
    final dayBooked = appState.acceptedSessionsForTutorOnDate(widget.tutor.id, _selectedDate);
    final hourlySlots = buildHourlyScheduleSlots(
      date: _selectedDate,
      windowStartMinutes: winStart,
      windowEndMinutes: winEnd,
      bookedSessions: dayBooked,
    );
    _snapStartToFirstAvailableSlot(hourlySlots);

    final hasFittingSlot = hourlySlots.any((s) => s.isAvailable);
    final hasConflict = !hasFittingSlot;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tutor rate & usual schedule subtitle
        Text(
          '${tutorRate > 0 ? '₱${tutorRate.round()}/hr' : 'Free Volunteer'} · 1 hr per session · ${widget.tutor.availableDays.join(', ')} (${widget.tutor.availableWindow})',
          style: AppTypography.bodySmall.copyWith(
            fontSize: 11.5,
            color: mutedText,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),

        // Preferred Schedule (Strict 1-hr Slot Picker)
        Text(
          'Preferred Schedule',
          style: AppTypography.titleMedium.copyWith(fontSize: 14, color: primaryText),
        ),
        const SizedBox(height: 8),

        AqentraDateStrip(
          dates: _upcomingDays,
          selectedDate: _selectedDate,
          tutorUsualDays: widget.tutor.availableDays,
          onSelect: (d) => setState(() {
            _selectedDate = d;
            _error = null;
          }),
        ),
        const SizedBox(height: 10),
        TutorHourlySlotList(
          slots: hourlySlots,
          selectedStartMinutes: _startMinutes,
          onSelectStartMinutes: (mins) => setState(() {
            _startMinutes = mins;
            _error = null;
          }),
        ),
        const SizedBox(height: 16),

        Text(
          'Choose Subject *',
          style: AppTypography.titleMedium.copyWith(fontSize: 14, color: primaryText),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: widget.tutor.subjects.map((subj) {
            final isSel = _selectedSubject == subj;
            return SubjectPill(
              subject: subj,
              isSelected: isSel,
              showPrefixHash: true,
              onTap: () => setState(() => _selectedSubject = subj),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        AqentraTextField(
          label: 'What topics or problems do you need help with? *',
          hint: 'e.g. Preparing for midterm on graph theory and dynamic programming...',
          controller: _descController,
          maxLines: 3,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: 14),

        if (tutorRate > 0) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Payment Method (Demo)',
                style: AppTypography.titleMedium.copyWith(fontSize: 13.5, color: primaryText),
              ),
              Text(
                'Simulated · No real charge',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.emerald : AppColors.emeraldDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final method in const ['GCash', 'Maya', 'Bank', 'Wallet']) ...[
                if (method != 'GCash') const SizedBox(width: 6),
                Expanded(
                  child: InkWell(
                    key: Key('request_pay_$method'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() {
                      _paymentMethod = method;
                      _error = null;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _paymentMethod == method ? AppColors.blurple : cardBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _paymentMethod == method ? AppColors.blurple : borderColor,
                        ),
                      ),
                      child: Text(
                        method,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: _paymentMethod == method ? Colors.white : primaryText,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
        ],

        // Escrow Hold Summary Row
        Container(
          key: const Key('request_escrow_summary'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tutorRate > 0
                    ? 'Escrow Hold via $_paymentMethod (1 hr @ ₱${tutorRate.round()}/hr)'
                    : 'Free Volunteer (1 hr)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: mutedText,
                ),
              ),
              Text(
                tutorRate > 0 ? '₱$estimatedCost.00' : '₱0',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: primaryText,
                ),
              ),
            ],
          ),
        ),

        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.coral,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 16),
        AqentraButton(
          label: hasConflict
              ? 'No Open Slots on This Day'
              : (tutorRate > 0
                  ? 'Pay ₱$estimatedCost.00 via $_paymentMethod & Confirm →'
                  : 'Confirm Tutoring Request →'),
          variant: ButtonVariant.primary,
          isFullWidth: true,
          onPressed: hasConflict
              ? null
              : () {
                  if (_selectedSubject == null) {
                    setState(() => _error = 'Please select a subject');
                    return;
                  }
                  if (_descController.text.trim().isEmpty) {
                    setState(() => _error = 'Please provide a short description');
                    return;
                  }
                  setState(() => _error = null);
                  final ok = widget.onSubmit(
                    _selectedSubject!,
                    _descController.text.trim(),
                    _sessionDuration,
                    _selectedStartDateTime,
                    false,
                    tutorRate > 0 ? _paymentMethod : 'Free',
                  );
                  if (!ok && mounted) {
                    setState(() {
                      _error = appState.errorMessage ?? 'Unable to submit tutoring request.';
                    });
                  }
                },
        ),
      ],
    );
  }
}
