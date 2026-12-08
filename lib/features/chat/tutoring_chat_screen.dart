import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_avatar.dart';
import '../../core/widgets/aqentra_bottom_sheet.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/aqentra_confirm_dialog.dart';
import '../../core/widgets/aqentra_text_field.dart';
import '../../core/widgets/xp_reward_overlay.dart';
import '../../models/chat_message_model.dart';
import '../../models/tutoring_model.dart';
import '../../state/app_state.dart';
import '../tutoring/widgets/rate_session_sheet.dart';
import '../tutoring/widgets/schedule_picker_widgets.dart';
import 'widgets/code_block.dart';

class TutoringChatScreen extends StatefulWidget {
  final String sessionId;
  final void Function(String route)? onNavigate;

  const TutoringChatScreen({
    super.key,
    required this.sessionId,
    this.onNavigate,
  });

  @override
  State<TutoringChatScreen> createState() => _TutoringChatScreenState();
}

class _TutoringChatScreenState extends State<TutoringChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isCodeMode = false;
  Timer? _typingDebounce;
  AppState? _appState;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    _messageController.addListener(_onTextChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _appState?.subscribeToChat(widget.sessionId);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newState = AqentraScope.of(context);
    if (_appState != newState) {
      _appState = newState;
      _appState?.subscribeToChat(widget.sessionId);
    }
  }

  void _onTextChanged() {
    final state = _appState;
    if (state == null) return;
    final text = _messageController.text;
    if (text.isNotEmpty) {
      state.setTyping(widget.sessionId, true);
      _typingDebounce?.cancel();
      _typingDebounce = Timer(const Duration(seconds: 2), () {
        if (mounted) {
          state.setTyping(widget.sessionId, false);
        }
      });
    } else {
      _typingDebounce?.cancel();
      state.setTyping(widget.sessionId, false);
    }
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _messageController.removeListener(_onTextChanged);
    _appState?.setTyping(widget.sessionId, false);
    _appState?.unsubscribeFromChat(widget.sessionId, notify: false);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSend(AppState appState) {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    if (text.length > AppConstants.maxChatLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Message is too long (maximum ${AppConstants.maxChatLength} characters).',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _typingDebounce?.cancel();
    appState.setTyping(widget.sessionId, false);

    final type = _isCodeMode || text.startsWith('```') ? 'code' : 'text';
    appState.sendChatMessage(
      widget.sessionId,
      text,
      messageType: type,
    );

    _messageController.clear();
    setState(() {
      _isCodeMode = false;
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);

    // Look up session
    TutoringSession? session;
    final matchingSessions = appState.sessions.where((s) => s.id == widget.sessionId);
    if (matchingSessions.isNotEmpty) {
      session = matchingSessions.first;
    }

    final isStudent = appState.currentUserId == session?.studentId;
    final String peerName = (session != null
        ? (isStudent ? session.tutorName : session.studentName)
        : null) ?? 'Tutoring Chat';
    final peerAvatar = isStudent ? session?.tutorAvatar : session?.studentAvatar;
    final peerId = isStudent ? session?.tutorId : session?.studentId;

    final isPeerOnline = appState.isPeerOnline(widget.sessionId, peerId);
    final isPeerTyping = appState.isPeerTyping(widget.sessionId, peerId);

    // Filter messages for this session
    final sessionMessages = appState.chatMessages
        .where((m) => m.sessionId == widget.sessionId)
        .toList();

    // Auto-scroll when new message arrives
    if (sessionMessages.length > _lastMessageCount) {
      _lastMessageCount = sessionMessages.length;
      _scrollToBottom();
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: AppColors.obsidian),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.of(context).pop();
            } else if (widget.onNavigate != null) {
              widget.onNavigate!('/messages');
            }
          },
        ),
        title: Row(
          children: [
            AqentraAvatar(
              name: peerName,
              imageUrl: peerAvatar,
              radius: 18,
              showOnlineDot: true,
              isOnline: isPeerOnline,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          peerName,
                          style: AppTypography.titleMedium.copyWith(fontSize: 16),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: (isPeerOnline ? AppColors.emerald : AppColors.slate).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isPeerOnline ? AppColors.emerald : AppColors.slate,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isPeerOnline ? 'Online' : 'Offline',
                              key: const Key('peer_online_status_text'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isPeerOnline ? AppColors.emerald : AppColors.slate,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (session != null)
                    Text(
                      '${session.subject} • Session',
                      style: AppTypography.bodySmall.copyWith(fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('chat_session_files_button'),
            tooltip: 'Session Study Materials',
            onPressed: () => _openSessionFilesSheet(
              sessionMessages.where((m) => m.messageType == 'material').toList(),
            ),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.folder_outlined, color: AppColors.obsidian, size: 22),
                if (sessionMessages.any((m) => m.messageType == 'material'))
                  Positioned(
                    right: -5,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: const BoxDecoration(
                        color: AppColors.blurple,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${sessionMessages.where((m) => m.messageType == 'material').length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (session != null &&
              (session.status.toLowerCase() == 'accepted' ||
                  (isStudent && session.status.toLowerCase() == 'pending')))
            PopupMenuButton<String>(
              key: const Key('chat_session_menu_btn'),
              tooltip: 'Session actions',
              icon: const Icon(Icons.more_vert_rounded, color: AppColors.obsidian),
              onSelected: (value) {
                if (value == 'complete') {
                  _confirmAndCompleteSession(appState, session!, isStudent);
                } else if (value == 'cancel') {
                  _confirmAndCancelSession(appState, session!);
                }
              },
              itemBuilder: (ctx) {
                final isDark = Theme.of(ctx).brightness == Brightness.dark;
                final completeColor = isDark ? AppColors.emerald : AppColors.emeraldDark;
                final status = session!.status.toLowerCase();
                return [
                  if (status == 'accepted')
                    PopupMenuItem<String>(
                      key: const Key('chat_complete_session_btn'),
                      value: 'complete',
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline_rounded, size: 18, color: completeColor),
                          const SizedBox(width: 10),
                          Text(
                            'Mark Session Complete',
                            style: TextStyle(fontWeight: FontWeight.w700, color: completeColor),
                          ),
                        ],
                      ),
                    ),
                  if (isStudent && status == 'pending')
                    PopupMenuItem<String>(
                      key: const Key('chat_cancel_session_btn'),
                      value: 'cancel',
                      child: Row(
                        children: [
                          const Icon(Icons.cancel_outlined, size: 18, color: AppColors.coral),
                          const SizedBox(width: 10),
                          Text(
                            session.isPaid ? 'Cancel & Refund' : 'Cancel Request',
                            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.coral),
                          ),
                        ],
                      ),
                    ),
                ];
              },
            ),
        ],
      ),
      body: Column(
        children: [
          if (session != null) _buildSessionActionBanner(appState, session, isStudent),
          // Messages List
          Expanded(
            child: sessionMessages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline_rounded, size: 48, color: AppColors.slate.withValues(alpha: 0.4)),
                        const SizedBox(height: 12),
                        Text(
                          'No messages yet in this session.',
                          style: AppTypography.bodyMedium.copyWith(color: AppColors.slate),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Say hello and introduce what you need help with!',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: sessionMessages.length,
                    itemBuilder: (context, index) {
                      final msg = sessionMessages[index];
                      final isMe = msg.senderId == appState.currentUserId;
                      return _buildMessageBubble(msg, isMe);
                    },
                  ),
          ),

          // Realtime Typing Indicator Bubble
          if (isPeerTyping)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  key: const Key('typing_indicator_bubble'),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.slateLight.withValues(alpha: 0.8)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$peerName is typing',
                        style: AppTypography.bodySmall.copyWith(
                          fontStyle: FontStyle.italic,
                          color: AppColors.blurple,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const SizedBox(
                        width: 10,
                        height: 10,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.blurple,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Message Composer
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              border: Border(
                top: BorderSide(color: AppColors.slateLight.withValues(alpha: 0.8), width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  // Attach Study Material Button
                  IconButton(
                    key: const Key('chat_attach_material_button'),
                    icon: const Icon(
                      Icons.attach_file_rounded,
                      color: AppColors.slate,
                    ),
                    tooltip: 'Share Study Material (Notes, PDF, Slides)',
                    onPressed: () => _openAttachMaterialSheet(appState),
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.slateLight,
                          width: 1.2,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: TextField(
                        key: const Key('chat_input_field'),
                        controller: _messageController,
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          color: AppColors.obsidian,
                          fontSize: 14,
                        ),
                        maxLines: 4,
                        minLines: 1,
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          hintStyle: TextStyle(
                            color: AppColors.slate.withValues(alpha: 0.7),
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.blurple,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: IconButton(
                      key: const Key('chat_send_button'),
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      onPressed: () => _handleSend(appState),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForMaterialType(String? type) {
    switch (type) {
      case 'PDFs':
        return Icons.picture_as_pdf_rounded;
      case 'Slides':
        return Icons.slideshow_rounded;
      default:
        return Icons.article_rounded;
    }
  }

  Color _colorForMaterialType(String? type) {
    switch (type) {
      case 'PDFs':
        return AppColors.coral;
      case 'Slides':
        return AppColors.amberDark;
      default:
        return AppColors.blurple;
    }
  }

  void _downloadMaterial(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('📥 Downloading "$title"...'),
        backgroundColor: AppColors.blurple,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openSessionFilesSheet(List<ChatMessage> materialMessages) {
    showAqentraBottomSheet(
      context: context,
      title: 'Session Study Materials (${materialMessages.length})',
      child: materialMessages.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.folder_open_rounded, size: 48, color: AppColors.slate.withValues(alpha: 0.4)),
                  const SizedBox(height: 10),
                  Text('No study materials shared yet', style: AppTypography.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Tap the paperclip icon in chat to share notes, PDFs, or slides.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall,
                  ),
                ],
              ),
            )
          : ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: materialMessages.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final m = materialMessages[index];
                  final title = m.attachmentTitle ?? m.body;
                  final type = m.attachmentType ?? 'Notes';
                  final accent = _colorForMaterialType(type);
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.slateLight),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(_iconForMaterialType(type), color: accent, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: AppTypography.titleMedium.copyWith(fontSize: 14),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$type • Shared by ${m.senderName ?? 'Peer'}',
                                style: AppTypography.bodySmall.copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.download_rounded, color: AppColors.blurple),
                          tooltip: 'Download',
                          onPressed: () => _downloadMaterial(title),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }

  void _openAttachMaterialSheet(AppState appState) {
    showAqentraBottomSheet(
      context: context,
      title: 'Share Study Material',
      child: _ChatAttachMaterialSheet(
        onSubmit: (title, type, url) {
          appState.sendChatMessage(
            widget.sessionId,
            'Shared study material: $title',
            messageType: 'material',
            attachmentTitle: title,
            attachmentType: type,
            attachmentUrl: url,
          );
          Navigator.of(context).pop();
          if (mounted) {
            XpRewardOverlay.show(
              context,
              xp: 25,
              message: 'Study Material Shared!',
            );
          }
          _scrollToBottom();
        },
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg, bool isMe) {
    final isCode = msg.messageType == 'code' || msg.body.contains('```');
    final isMaterial = msg.messageType == 'material';

    if (isMaterial) {
      final title = msg.attachmentTitle ?? msg.body;
      final type = msg.attachmentType ?? 'Notes';
      final accent = _colorForMaterialType(type);
      return Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          key: Key('chat_bubble_${msg.id}'),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.80,
          ),
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_iconForMaterialType(type), color: accent, size: 22),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type.toUpperCase(),
                      style: AppTypography.labelPill.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: AppTypography.titleMedium.copyWith(fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(Icons.download_rounded, color: AppColors.blurple, size: 20),
                tooltip: 'Download Material',
                onPressed: () => _downloadMaterial(title),
              ),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        key: Key('chat_bubble_${msg.id}'),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: isCode ? const EdgeInsets.all(8) : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? AppColors.blurple : AppColors.cardBg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(4),
            bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(16),
          ),
          border: isMe
              ? null
              : Border.all(color: AppColors.slateLight, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (isCode)
              CodeBlock(code: msg.body)
            else
              Text(
                msg.body,
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 14,
                  height: 1.35,
                  color: isMe ? Colors.white : AppColors.obsidian,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmAndCompleteSession(
    AppState appState,
    TutoringSession session,
    bool isStudent,
  ) async {
    final confirmed = await showAqentraConfirmDialog(
      context: context,
      title: 'Mark Session as Completed?',
      message: session.isPaid
          ? 'This will release the ₱${session.totalAmount.toStringAsFixed(0)} escrow payout to ${session.tutorName} and cannot be undone.'
          : 'This will mark your tutoring session with ${session.tutorName} as completed.',
      confirmLabel: 'Confirm ✓',
      cancelLabel: 'Cancel',
    );
    if (confirmed != true || !mounted) return;

    final ok = appState.completeTutoringSession(session.id);
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            session.isPaid
                ? 'Session completed! ₱${session.tutorPayout.toStringAsFixed(0)} released.'
                : 'Session marked as completed!',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.emeraldDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (isStudent) {
        final completed = appState.sessions.firstWhere(
          (s) => s.id == session.id,
          orElse: () => session.copyWith(status: 'completed'),
        );
        if (!completed.isRated) {
          RateSessionSheet.show(context, session: completed);
        }
      }
    }
  }

  Future<void> _confirmAndCancelSession(
    AppState appState,
    TutoringSession session,
  ) async {
    final confirmed = await showAqentraConfirmDialog(
      context: context,
      title: 'Cancel Tutoring Request?',
      message: session.isPaid
          ? 'This will cancel your request and refund ₱${session.totalAmount.toStringAsFixed(0)} back to your wallet.'
          : 'This will cancel your tutoring request with ${session.tutorName}.',
      confirmLabel: 'Cancel Request',
      cancelLabel: 'Keep Request',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    final ok = appState.declineOrCancelSession(session.id, declined: false);
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            session.isPaid
                ? 'Request cancelled · ₱${session.totalAmount.toStringAsFixed(0)} refunded.'
                : 'Tutoring request cancelled.',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openChangeTimeDialog(AppState appState, TutoringSession session) async {
    final tutorMatches = appState.tutors.where((t) => t.id == session.tutorId);
    final usualDays = tutorMatches.isNotEmpty ? tutorMatches.first.availableDays : const <String>[];
    final usualWindow = tutorMatches.isNotEmpty ? tutorMatches.first.availableWindow : null;
    final startMins = session.scheduledAt.hour * 60 + session.scheduledAt.minute;
    final newDateTime = await showAqentraHourlyRescheduleDialog(
      context: context,
      appState: appState,
      tutorId: session.tutorId,
      initialDate: session.scheduledAt,
      initialStartMinutes: startMins,
      tutorUsualDays: usualDays,
      tutorAvailableWindow: usualWindow,
      excludeSessionId: session.id,
    );
    if (newDateTime == null || !mounted) return;
    final ok = appState.rescheduleTutoringSession(session.id, newDateTime);
    if (!mounted) return;
    if (ok) {
      final label = '${formatAqWeekday(newDateTime)} · ${formatAqSessionRange(newDateTime, session.durationMinutes)}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Updated to $label', style: const TextStyle(color: Colors.white)),
          backgroundColor: AppColors.emeraldDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (appState.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appState.errorMessage!, style: const TextStyle(color: Colors.white)),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildSessionActionBanner(AppState appState, TutoringSession session, bool isStudent) {
    final status = session.status.toLowerCase();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bannerBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryText = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedText = isDark ? AppColors.darkTextMuted : AppColors.slate;
    final hasConflict = (status == 'accepted' || status == 'pending') &&
        appState.findTutorScheduleConflict(
              session.tutorId,
              session.scheduledAt,
              session.durationMinutes,
              excludeSessionId: session.id,
            ) !=
            null;

    String summary;
    Color accentColor;
    if (status == 'pending') {
      accentColor = isDark ? AppColors.amber : AppColors.amberDark;
      summary = isStudent
          ? (session.isPaid
              ? 'Pending approval · ₱${session.totalAmount.toStringAsFixed(0)} in escrow'
              : 'Pending tutor approval')
          : (session.isPaid
              ? 'New request · +₱${session.tutorPayout.toStringAsFixed(0)} payout on completion'
              : 'New volunteer request');
    } else if (status == 'accepted') {
      accentColor = hasConflict
          ? AppColors.coral
          : (isDark ? AppColors.emerald : AppColors.emeraldDark);
      if (hasConflict) {
        summary = '⚠ Time conflict · Tap Change Time';
      } else {
        summary = session.isPaid
            ? 'Confirmed · ₱${session.totalAmount.toStringAsFixed(0)} held in escrow'
            : 'Confirmed free session';
      }
    } else if (status == 'completed') {
      accentColor = AppColors.blurple;
      if (session.isRated) {
        summary = 'Completed · Rated ${session.studentRating!.toStringAsFixed(1)} ★';
      } else {
        summary = session.isPaid ? 'Completed · Escrow released' : 'Completed session';
      }
    } else {
      accentColor = AppColors.coral;
      summary = session.isPaid ? '${status[0].toUpperCase()}${status.substring(1)} · Escrow refunded' : 'Session $status';
    }

    final scheduleSubtitle = (status == 'accepted' || status == 'pending')
        ? '${formatAqWeekday(session.scheduledAt)}, ${formatAqShortDate(session.scheduledAt)} · ${formatAqSessionRange(session.scheduledAt, session.durationMinutes)}'
        : null;

    return Container(
      key: const Key('chat_session_action_bar'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: hasConflict ? AppColors.coral.withValues(alpha: 0.08) : bannerBg,
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  summary,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: hasConflict ? AppColors.coral : primaryText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (scheduleSubtitle != null)
                  Text(
                    scheduleSubtitle,
                    key: const Key('chat_session_schedule_text'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: mutedText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (!isStudent && status == 'pending') ...[
            const SizedBox(width: 8),
            InkWell(
              key: const Key('chat_accept_session_btn'),
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                final ok = appState.acceptTutoringSession(session.id);
                if (!ok && mounted && appState.errorMessage != null) {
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
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.blurple,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Accept',
                  style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              key: const Key('chat_decline_session_btn'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => appState.declineOrCancelSession(session.id, declined: true),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.coral.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Decline',
                  style: TextStyle(color: AppColors.coral, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ] else if (status == 'accepted') ...[
            const SizedBox(width: 8),
            InkWell(
              key: const Key('chat_change_time_btn'),
              borderRadius: BorderRadius.circular(10),
              onTap: () => _openChangeTimeDialog(appState, session),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.blurple,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Change Time',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ] else if (status == 'completed' && isStudent && !session.isRated) ...[
            const SizedBox(width: 8),
            InkWell(
              key: const Key('chat_rate_session_btn'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => RateSessionSheet.show(context, session: session),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.amber,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Rate ★',
                  style: TextStyle(
                    color: AppColors.obsidian,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ] else if (status == 'completed' && session.isRated) ...[
            const SizedBox(width: 8),
            Container(
              key: const Key('chat_rated_badge'),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.amber.withValues(alpha: isDark ? 0.2 : 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Rated ★ ${session.studentRating!.toStringAsFixed(1)}',
                style: TextStyle(
                  color: isDark ? AppColors.amber : AppColors.amberDark,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ] else
            Text(
              'Closed',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: mutedText),
            ),
        ],
      ),
    );
  }
}

class _ChatAttachMaterialSheet extends StatefulWidget {
  final void Function(String title, String type, String url) onSubmit;

  const _ChatAttachMaterialSheet({required this.onSubmit});

  @override
  State<_ChatAttachMaterialSheet> createState() => _ChatAttachMaterialSheetState();
}

class _ChatAttachMaterialSheetState extends State<_ChatAttachMaterialSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _urlController = TextEditingController(
    text: 'https://umindanao.edu.ph/files/session-notes.pdf',
  );
  String _selectedType = 'PDFs';
  String? _error;

  String? _pickedFileName;

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pickLocalFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx', 'txt', 'png', 'jpg', 'jpeg'],
      );
      if (result.isNotEmpty) {
        final file = result.first;
        if (!mounted) return;
        setState(() {
          _pickedFileName = file.name;
          if (_titleController.text.trim().isEmpty) {
            final dotIdx = file.name.lastIndexOf('.');
            _titleController.text = dotIdx > 0 ? file.name.substring(0, dotIdx) : file.name;
          }
          _urlController.text = file.path ?? 'local://${file.name}';
          _error = null;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unable to open device file picker.');
    }
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.length < 4) {
      setState(() => _error = 'Title must be at least 4 characters');
      return;
    }
    widget.onSubmit(title, _selectedType, _urlController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          OutlinedButton.icon(
            key: const Key('chat_pick_local_file_btn'),
            onPressed: _pickLocalFile,
            icon: const Icon(Icons.upload_file_rounded, size: 18),
            label: Text(
              _pickedFileName != null ? 'Selected: $_pickedFileName' : 'Choose File from Device',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.blurple,
              side: BorderSide(color: AppColors.blurple.withValues(alpha: 0.4)),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 14),
          AqentraTextField(
            label: 'Material Title *',
            hint: 'e.g. Midterm Graph Algorithms Cheat Sheet',
            controller: _titleController,
          ),
          const SizedBox(height: 14),
          Text(
            'Material Type *',
            style: AppTypography.titleMedium.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Row(
            children: ['Notes', 'PDFs', 'Slides'].map((type) {
              final isSel = _selectedType == type;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  key: Key('chat_material_type_$type'),
                  label: Text(type),
                  selected: isSel,
                  selectedColor: AppColors.blurple,
                  backgroundColor: AppColors.canvas,
                  labelStyle: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13,
                    fontWeight: isSel ? FontWeight.w600 : FontWeight.normal,
                    color: isSel ? Colors.white : AppColors.obsidian,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSel ? AppColors.blurple : AppColors.slateLight,
                    ),
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _selectedType = type);
                  },
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          AqentraTextField(
            label: 'File Link / URL',
            hint: 'https://umindanao.edu.ph/files/session-notes.pdf',
            controller: _urlController,
          ),
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(
              _error!,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.coral,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 18),
          AqentraButton(
            label: 'Share in Chat (+25 XP) →',
            variant: ButtonVariant.primary,
            isFullWidth: true,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
