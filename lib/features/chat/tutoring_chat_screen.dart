import 'dart:async';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/file_download_helper.dart';
import '../../core/widgets/aqentra_avatar.dart';
import '../../core/widgets/aqentra_bottom_sheet.dart';
import '../../core/widgets/aqentra_confirm_dialog.dart';
import '../../core/widgets/question_image_gallery.dart';
import '../../core/widgets/xp_reward_overlay.dart';
import '../../models/chat_message_model.dart';
import '../../models/tutoring_model.dart';
import '../../state/app_state.dart';
import '../profile/public_profile_screen.dart';
import '../tutoring/widgets/rate_session_sheet.dart';
import '../tutoring/widgets/schedule_picker_widgets.dart';
import 'widgets/code_block.dart';

class TutoringChatScreen extends StatefulWidget {
  final String sessionId;
  final void Function(String route)? onNavigate;
  final Future<({String name, String? path})?> Function()? onPickAttachment;

  const TutoringChatScreen({
    super.key,
    required this.sessionId,
    this.onNavigate,
    this.onPickAttachment,
  });

  @override
  State<TutoringChatScreen> createState() => _TutoringChatScreenState();
}

class _TutoringChatScreenState extends State<TutoringChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isCodeMode = false;
  ({String title, String type, String url, String fileName})? _stagedAttachment;
  ChatMessage? _replyingTo;
  ChatMessage? _editingMessage;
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
    final staged = _stagedAttachment;
    if (text.isEmpty && staged == null) return;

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

    if (_editingMessage != null) {
      if (text.isEmpty) return;
      appState.editChatMessage(_editingMessage!.id, text);
      _messageController.clear();
      setState(() {
        _editingMessage = null;
        _isCodeMode = false;
      });
      return;
    }

    final reply = _replyingTo;
    final replySnippet = reply == null
        ? null
        : (reply.messageType == 'material'
            ? '${reply.attachmentType ?? "Attachment"}: ${reply.attachmentTitle ?? reply.body}'
            : reply.body);

    if (staged != null) {
      appState.sendChatMessage(
        widget.sessionId,
        text.isNotEmpty ? text : 'Shared ${staged.type}: ${staged.fileName}',
        messageType: 'material',
        attachmentTitle: staged.fileName,
        attachmentType: staged.type,
        attachmentUrl: staged.url,
        replyToMessageId: reply?.id,
        replyToSenderName: reply?.senderName ?? 'Peer',
        replyToBody: replySnippet,
      );
      _messageController.clear();
      setState(() {
        _stagedAttachment = null;
        _replyingTo = null;
        _isCodeMode = false;
      });
      _scrollToBottom();
      return;
    }

    final type = _isCodeMode || text.startsWith('```') ? 'code' : 'text';
    appState.sendChatMessage(
      widget.sessionId,
      text,
      messageType: type,
      replyToMessageId: reply?.id,
      replyToSenderName: reply?.senderName ?? 'Peer',
      replyToBody: replySnippet,
    );

    _messageController.clear();
    setState(() {
      _replyingTo = null;
      _isCodeMode = false;
    });
    _scrollToBottom();
  }

  void _openPeerProfile(String? peerId) {
    if (peerId == null || peerId.isEmpty) return;
    if (widget.onNavigate != null) {
      widget.onNavigate!('/user/$peerId');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PublicProfileScreen(
            userId: peerId,
            onNavigate: widget.onNavigate,
          ),
        ),
      );
    }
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
    final peerId = isStudent ? session?.tutorId : session?.studentId;
    final peerAvatar = appState.avatarForUser(
      peerId,
      fallback: isStudent ? session?.tutorAvatar : session?.studentAvatar,
    );

    final isPeerOnline = appState.isPeerOnline(widget.sessionId, peerId);
    final isPeerTyping = appState.isPeerTyping(widget.sessionId, peerId);

    // Filter messages across all sessions with this peer so repeat bookings keep chat history
    final peerSessionIds = session != null
        ? appState.sessions
            .where((s) => s.tutorId == session!.tutorId && s.studentId == session.studentId)
            .map((s) => s.id)
            .toSet()
        : {widget.sessionId};
    final sessionMessages = appState.chatMessages
        .where((m) => peerSessionIds.contains(m.sessionId))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    // Auto-scroll when new message arrives & mark peer messages seen
    if (sessionMessages.length > _lastMessageCount) {
      _lastMessageCount = sessionMessages.length;
      _scrollToBottom();
    }
    if (sessionMessages.any(
      (m) => m.senderId != appState.currentUserId && m.status != 'seen',
    )) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) appState.markChatMessagesSeen(widget.sessionId);
      });
    }

    var lastMyMsgIndex = -1;
    for (var i = sessionMessages.length - 1; i >= 0; i--) {
      final m = sessionMessages[i];
      if (m.senderId == appState.currentUserId && m.messageType != 'system') {
        lastMyMsgIndex = i;
        break;
      }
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
        title: InkWell(
          key: const Key('chat_peer_profile_btn'),
          borderRadius: BorderRadius.circular(12),
          onTap: peerId != null ? () => _openPeerProfile(peerId) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                AqentraAvatar(
                  name: peerName,
                  imageUrl: peerAvatar,
                  radius: 18,
                  showOnlineDot: true,
                  isOnline: isPeerOnline,
                  equippedCosmetic: peerId != null ? appState.cosmeticForUser(peerId) : null,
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
                          '${session.subject} • Tap to view profile',
                          style: AppTypography.bodySmall.copyWith(fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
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
                  _confirmAndCancelSession(appState, session!, isStudent);
                }
              },
              itemBuilder: (ctx) {
                final isDark = Theme.of(ctx).brightness == Brightness.dark;
                final completeColor = isDark ? AppColors.emerald : AppColors.emeraldDark;
                final status = session!.status.toLowerCase();
                return [
                  if (isStudent && status == 'accepted')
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
                  if (status == 'accepted' || (isStudent && status == 'pending'))
                    PopupMenuItem<String>(
                      key: const Key('chat_cancel_session_btn'),
                      value: 'cancel',
                      child: Row(
                        children: [
                          const Icon(Icons.cancel_outlined, size: 18, color: AppColors.coral),
                          const SizedBox(width: 10),
                          Text(
                            session.isPaid
                                ? (status == 'accepted' ? 'Cancel Session & Refund' : 'Cancel & Refund')
                                : (status == 'accepted' ? 'Cancel Session' : 'Cancel Request'),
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
                      final myName = appState.currentUser?.displayName ?? 'You';
                      final myAvatar = appState.currentUser?.avatarUrl;
                      return _buildMessageBubble(
                        msg,
                        isMe,
                        senderName: isMe ? myName : peerName,
                        senderAvatar: isMe ? myAvatar : peerAvatar,
                        peerName: peerName,
                        peerAvatar: peerAvatar,
                        peerId: peerId,
                        showDeliveryStatus: index == lastMyMsgIndex,
                      );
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_editingMessage != null) ...[
                    Container(
                      key: const Key('chat_editing_banner'),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.amber.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.edit_rounded, size: 16, color: AppColors.amberDark),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Editing message',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.amberDark,
                                  ),
                                ),
                                Text(
                                  _editingMessage!.body,
                                  style: const TextStyle(fontSize: 12, color: AppColors.obsidian),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            key: const Key('chat_cancel_edit_btn'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              _messageController.clear();
                              setState(() => _editingMessage = null);
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.close_rounded, size: 16, color: AppColors.slate),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (_replyingTo != null) ...[
                    Container(
                      key: const Key('chat_replying_banner'),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.blurple.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.blurple.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.reply_rounded, size: 16, color: AppColors.blurple),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Replying to ${_replyingTo!.senderName ?? 'Peer'}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.blurple,
                                  ),
                                ),
                                Text(
                                  _replyingTo!.messageType == 'material'
                                      ? '${_replyingTo!.attachmentType ?? 'Attachment'}: ${_replyingTo!.attachmentTitle ?? _replyingTo!.body}'
                                      : _replyingTo!.body,
                                  style: const TextStyle(fontSize: 12, color: AppColors.obsidian),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            key: const Key('chat_cancel_reply_btn'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _replyingTo = null),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.close_rounded, size: 16, color: AppColors.slate),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_stagedAttachment != null) ...[
                    Container(
                      key: const Key('chat_staged_attachment_chip'),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _colorForMaterialType(_stagedAttachment!.type).withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          if (_stagedAttachment!.type == 'Image' &&
                              _stagedAttachment!.url.startsWith('data:image/'))
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: QuestionImageGallery.buildImageWidget(
                                _stagedAttachment!.url,
                                width: 36,
                                height: 36,
                                fit: BoxFit.cover,
                              ),
                            )
                          else
                            Icon(
                              _iconForMaterialType(_stagedAttachment!.type),
                              size: 18,
                              color: _colorForMaterialType(_stagedAttachment!.type),
                            ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${_stagedAttachment!.fileName} · ${_stagedAttachment!.type}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.obsidian,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          InkWell(
                            key: const Key('chat_clear_staged_attachment_btn'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _stagedAttachment = null),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.close_rounded, size: 16, color: AppColors.slate),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Row(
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
      case 'Image':
        return Icons.image_rounded;
      case 'PDF':
      case 'PDFs':
        return Icons.picture_as_pdf_rounded;
      case 'Docs':
        return Icons.description_rounded;
      case 'Slides':
        return Icons.slideshow_rounded;
      case 'File':
        return Icons.insert_drive_file_rounded;
      default:
        return Icons.article_rounded;
    }
  }

  Color _colorForMaterialType(String? type) {
    switch (type) {
      case 'Image':
        return AppColors.emeraldDark;
      case 'PDF':
      case 'PDFs':
        return AppColors.coral;
      case 'Docs':
        return AppColors.blurple;
      case 'Slides':
        return AppColors.amberDark;
      default:
        return AppColors.slate;
    }
  }

  Future<void> _downloadMaterial(String title, [String? url]) async {
    final downloadable =
        url != null && (url.startsWith('data:') || url.startsWith('http://') || url.startsWith('https://'));
    if (downloadable) {
      final ok = await triggerFileDownload(url, title);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? '📥 Downloading "$title"...' : 'Unable to download "$title" on this platform.'),
          backgroundColor: ok ? AppColors.emeraldDark : AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('📥 "$title" is a local-only placeholder (no file data attached).'),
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
                          onPressed: () => _downloadMaterial(title, m.attachmentUrl),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }

  static const Set<String> _videoExtensions = {
    'mp4',
    'mov',
    'avi',
    'mkv',
    'webm',
    'flv',
    'wmv',
    'm4v',
    '3gp',
  };

  String _detectAttachmentType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp')) {
      return 'Image';
    }
    if (lower.endsWith('.pdf')) return 'PDF';
    if (lower.endsWith('.ppt') || lower.endsWith('.pptx')) return 'Slides';
    if (lower.endsWith('.doc') ||
        lower.endsWith('.docx') ||
        lower.endsWith('.txt') ||
        lower.endsWith('.md') ||
        lower.endsWith('.rtf')) {
      return 'Docs';
    }
    return 'File';
  }

  String _mimeForFileName(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.doc')) return 'application/msword';
    if (lower.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (lower.endsWith('.ppt')) return 'application/vnd.ms-powerpoint';
    if (lower.endsWith('.pptx')) {
      return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
    }
    if (lower.endsWith('.txt') || lower.endsWith('.md')) return 'text/plain';
    return 'application/octet-stream';
  }

  Future<void> _openAttachMaterialSheet(AppState appState) async {
    try {
      String? pickedName;
      String? pickedPath;
      List<int>? pickedBytes;

      if (widget.onPickAttachment != null) {
        final picked = await widget.onPickAttachment!();
        if (picked == null) return;
        pickedName = picked.name;
        pickedPath = picked.path;
      } else {
        final result = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: [
            'png',
            'jpg',
            'jpeg',
            'gif',
            'webp',
            'pdf',
            'doc',
            'docx',
            'ppt',
            'pptx',
            'txt',
            'md',
          ],
        );
        if (!mounted || result.isEmpty) return;
        final file = result.first;
        pickedName = file.name;
        pickedPath = kIsWeb ? null : file.path;
        pickedBytes = await file.xFile.readAsBytes();
      }

      if (!mounted) return;
      final fileName = pickedName;
      if (fileName.isEmpty) return;
      final dotIdx = fileName.lastIndexOf('.');
      final ext = dotIdx != -1 ? fileName.substring(dotIdx + 1).toLowerCase() : '';
      if (_videoExtensions.contains(ext)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Video attachments are not supported. Please choose an image, PDF, doc, or slides.',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.coral,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final title = dotIdx > 0 ? fileName.substring(0, dotIdx) : fileName;
      final type = _detectAttachmentType(fileName);
      String url = pickedPath ?? 'local://$fileName';
      if (widget.onPickAttachment == null &&
          (pickedBytes == null || pickedBytes.isEmpty)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to read file bytes. Please try another file.',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.coral,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      if (pickedBytes != null && pickedBytes.isNotEmpty) {
        if (pickedBytes.length > 5 * 1024 * 1024) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'File exceeds 5 MB limit. Please choose a smaller file.',
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: AppColors.coral,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        final mime = _mimeForFileName(fileName);
        url = 'data:$mime;base64,${base64Encode(pickedBytes)}';
      }

      setState(() {
        _stagedAttachment = (
          title: title,
          type: type,
          url: url,
          fileName: fileName,
        );
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to open device file picker.',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildMessageBubble(
    ChatMessage msg,
    bool isMe, {
    String senderName = 'Peer',
    String? senderAvatar,
    String peerName = 'Peer',
    String? peerAvatar,
    String? peerId,
    bool showDeliveryStatus = false,
  }) {
    if (msg.messageType == 'system') {
      return Center(
        child: Container(
          key: Key('chat_bubble_${msg.id}'),
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.emerald.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            msg.body,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.emeraldDark,
            ),
          ),
        ),
      );
    }

    final isCode = msg.messageType == 'code' || msg.body.contains('```');
    final isMaterial = msg.messageType == 'material';
    final avatarWidget = Padding(
      padding: EdgeInsets.only(
        left: isMe ? 8 : 0,
        right: isMe ? 0 : 8,
        bottom: 4,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: !isMe && peerId != null ? () => _openPeerProfile(peerId) : null,
        child: AqentraAvatar(
          name: senderName,
          imageUrl: AqentraScope.of(context).avatarForUser(
            msg.senderId,
            fallback: senderAvatar,
          ),
          radius: 13,
          equippedCosmetic: AqentraScope.of(context).cosmeticForUser(msg.senderId),
        ),
      ),
    );

    Widget buildQuotedReply(bool onDarkBubble) {
      if (msg.replyToBody == null || msg.replyToBody!.isEmpty) {
        return const SizedBox.shrink();
      }
      return Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: onDarkBubble
              ? Colors.white.withValues(alpha: 0.16)
              : AppColors.canvas,
          borderRadius: BorderRadius.circular(8),
          border: Border(
            left: BorderSide(
              color: onDarkBubble ? Colors.white : AppColors.blurple,
              width: 3,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              msg.replyToSenderName ?? 'Peer',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: onDarkBubble ? Colors.white : AppColors.blurple,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              msg.replyToBody!,
              style: TextStyle(
                fontSize: 11.5,
                color: onDarkBubble
                    ? Colors.white.withValues(alpha: 0.9)
                    : AppColors.slate,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
    }

    Widget buildActionButton() {
      return PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        iconSize: 16,
        tooltip: 'Message actions',
        icon: Icon(
          Icons.more_vert_rounded,
          size: 16,
          color: AppColors.slate.withValues(alpha: 0.65),
        ),
        onSelected: (val) {
          if (val == 'reply') {
            setState(() {
              _editingMessage = null;
              _replyingTo = msg.copyWith(senderName: senderName);
            });
          } else if (val == 'edit') {
            setState(() {
              _replyingTo = null;
              _editingMessage = msg;
              _messageController.text = msg.body;
            });
          } else if (val == 'helpful') {
            final ok = AqentraScope.of(context).markAttachmentHelpful(msg.id);
            if (ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '🎉 Marked helpful! +20 XP & +5 pts awarded to $senderName.',
                    style: const TextStyle(color: Colors.white),
                  ),
                  backgroundColor: AppColors.emeraldDark,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(
            value: 'reply',
            child: Row(
              children: [
                Icon(Icons.reply_rounded, size: 16, color: AppColors.blurple),
                SizedBox(width: 8),
                Text('Reply'),
              ],
            ),
          ),
          if (isMe && !isMaterial)
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 16, color: AppColors.amberDark),
                  SizedBox(width: 8),
                  Text('Edit'),
                ],
              ),
            ),
          if (!isMe && isMaterial && !msg.isHelpful)
            const PopupMenuItem(
              value: 'helpful',
              child: Row(
                children: [
                  Icon(Icons.thumb_up_outlined, size: 16, color: AppColors.emeraldDark),
                  SizedBox(width: 8),
                  Text('Mark Helpful (+20 XP)'),
                ],
              ),
            ),
        ],
      );
    }

    if (isMaterial) {
      final title = msg.attachmentTitle ?? msg.body;
      final type = msg.attachmentType ?? _detectAttachmentType(title);
      final accent = _colorForMaterialType(type);
      final url = msg.attachmentUrl;
      final isImage = type == 'Image' ||
          (url != null && url.startsWith('data:image/')) ||
          _detectAttachmentType(title) == 'Image';
      final hasRenderableImage = isImage &&
          url != null &&
          (url.startsWith('data:image/') ||
              url.startsWith('http://') ||
              url.startsWith('https://'));

      final attachmentCard = hasRenderableImage
          ? Container(
              key: Key('chat_bubble_${msg.id}'),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  buildQuotedReply(false),
                  GestureDetector(
                    onTap: () => QuestionImageGallery.openLightbox(context, [url]),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.72,
                              maxHeight: 320,
                            ),
                            child: QuestionImageGallery.buildImageWidget(
                              url,
                              fit: BoxFit.contain,
                            ),
                          ),
                          Positioned(
                            left: 8,
                            bottom: 8,
                            child: Material(
                              color: Colors.black.withValues(alpha: 0.6),
                              shape: const CircleBorder(),
                              child: InkWell(
                                key: Key('chat_download_${msg.id}'),
                                customBorder: const CircleBorder(),
                                onTap: () => _downloadMaterial(title, url),
                                child: const Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Icon(
                                    Icons.download_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (msg.isHelpful) ...[
                    const SizedBox(height: 6),
                    Container(
                      key: Key('chat_helpful_badge_${msg.id}'),
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.emerald.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.emerald.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.thumb_up_rounded, size: 12, color: AppColors.emeraldDark),
                          SizedBox(width: 5),
                          Text(
                            'Helpful · +20 XP & +5 pts awarded',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.emeraldDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            )
          : Container(
              key: Key('chat_bubble_${msg.id}'),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.76,
              ),
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(10),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  buildQuotedReply(false),
                  if (isImage) ...[
                    Container(
                      width: double.infinity,
                      height: 110,
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.slateLight),
                      ),
                      alignment: Alignment.center,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.broken_image_outlined, color: AppColors.slate, size: 26),
                          SizedBox(height: 4),
                          Text(
                            'Image preview unavailable',
                            style: TextStyle(fontSize: 11, color: AppColors.slate),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(_iconForMaterialType(type), color: accent, size: 20),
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
                        key: Key('chat_download_${msg.id}'),
                        icon: const Icon(Icons.download_rounded, color: AppColors.blurple, size: 20),
                        tooltip: 'Download $type',
                        onPressed: () => _downloadMaterial(title, url),
                      ),
                    ],
                  ),
                  if (msg.isHelpful) ...[
                    const SizedBox(height: 8),
                    Container(
                      key: Key('chat_helpful_badge_${msg.id}'),
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.emerald.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.emerald.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.thumb_up_rounded, size: 12, color: AppColors.emeraldDark),
                          SizedBox(width: 5),
                          Text(
                            'Helpful · +20 XP & +5 pts awarded',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.emeraldDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );

      return Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: isMe
            ? [buildActionButton(), attachmentCard, avatarWidget]
            : [avatarWidget, attachmentCard, buildActionButton()],
      );
    }

    final bubble = Container(
      key: Key('chat_bubble_${msg.id}'),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.68,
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
          buildQuotedReply(isMe),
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
          if (msg.isEdited) ...[
            const SizedBox(height: 3),
            Text(
              'Edited',
              key: Key('chat_edited_label_${msg.id}'),
              style: TextStyle(
                fontSize: 10,
                fontStyle: FontStyle.italic,
                color: isMe
                    ? Colors.white.withValues(alpha: 0.78)
                    : AppColors.slate,
              ),
            ),
          ],
        ],
      ),
    );

    final row = Row(
      mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: isMe
          ? [buildActionButton(), bubble, avatarWidget]
          : [avatarWidget, bubble, buildActionButton()],
    );

    if (!isMe || !showDeliveryStatus) return row;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        row,
        Padding(
          padding: const EdgeInsets.only(right: 34, top: 2, bottom: 4),
          child: Row(
            key: const Key('chat_delivery_status_row'),
            mainAxisSize: MainAxisSize.min,
            children: [
              if (msg.status == 'seen') ...[
                AqentraAvatar(
                  name: peerName,
                  imageUrl: peerAvatar,
                  radius: 7,
                ),
                const SizedBox(width: 4),
                const Text(
                  'Seen',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slate,
                  ),
                ),
              ] else ...[
                Icon(
                  msg.status == 'delivered'
                      ? Icons.done_all_rounded
                      : Icons.check_rounded,
                  size: 13,
                  color: AppColors.slate,
                ),
                const SizedBox(width: 3),
                Text(
                  msg.status == 'delivered' ? 'Delivered' : 'Sent',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slate,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmAndCompleteSession(
    AppState appState,
    TutoringSession session,
    bool isStudent,
  ) async {
    final notStartedYet = DateTime.now().isBefore(session.scheduledAt);
    final scheduleNote = notStartedYet
        ? '\n\nNote: This session is scheduled for ${formatAqWeekday(session.scheduledAt)}, ${formatAqShortDate(session.scheduledAt)} · ${formatAqSessionRange(session.scheduledAt, session.durationMinutes)} and has not started yet.'
        : '';
    final confirmed = await showAqentraConfirmDialog(
      context: context,
      title: 'Mark Session as Completed?',
      message: (session.isPaid
              ? 'This will release the ₱${session.totalAmount.toStringAsFixed(0)} escrow payout to ${session.tutorName} and cannot be undone.'
              : 'This will mark your tutoring session with ${session.tutorName} as completed.') +
          scheduleNote,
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
    bool isStudent,
  ) async {
    final isAccepted = session.status.toLowerCase() == 'accepted';
    final refundMsg = isStudent
        ? 'refund ₱${session.totalAmount.toStringAsFixed(0)} back to your wallet.'
        : 'refund ₱${session.totalAmount.toStringAsFixed(0)} back to ${session.studentName}.';
    final confirmed = await showAqentraConfirmDialog(
      context: context,
      title: isAccepted ? 'Cancel Tutoring Session?' : 'Cancel Tutoring Request?',
      message: session.isPaid
          ? 'This will cancel the ${isAccepted ? 'scheduled session' : 'request'} and $refundMsg'
          : 'This will cancel the tutoring ${isAccepted ? 'session' : 'request'}.',
      confirmLabel: isAccepted ? 'Cancel Session' : 'Cancel Request',
      cancelLabel: isAccepted ? 'Keep Session' : 'Keep Request',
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
          ] else if (isStudent && status == 'pending') ...[
            Text(
              'Pending',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: mutedText),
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
