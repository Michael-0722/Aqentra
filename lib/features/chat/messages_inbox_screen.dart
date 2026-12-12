import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_app_bar.dart';
import '../../core/widgets/aqentra_avatar.dart';
import '../../core/widgets/aqentra_bottom_nav.dart';
import '../../core/widgets/aqentra_button.dart';
import '../../core/widgets/hover_card.dart';
import '../../core/widgets/status_pill.dart';
import '../../core/widgets/subject_pill.dart';
import '../../core/widgets/verified_badge.dart';
import '../../models/tutoring_model.dart';
import '../../state/app_state.dart';
import '../tutoring/widgets/rate_session_sheet.dart';

class MessagesInboxScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const MessagesInboxScreen({super.key, this.onNavigate});

  @override
  State<MessagesInboxScreen> createState() => _MessagesInboxScreenState();
}

class _MessagesInboxScreenState extends State<MessagesInboxScreen> {
  String _selectedFilter = 'All'; // All, Active, Completed
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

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
        _navigateTo('/tutoring');
        break;
      case 3:
        // Already on messages/chats
        break;
    }
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return '${dt.month}/${dt.day}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);
    final user = appState.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCardBg : AppColors.cardBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
    final primaryTextColor = isDark ? AppColors.darkText : AppColors.obsidian;
    final mutedTextColor = isDark ? AppColors.darkTextMuted : AppColors.slate;

    // Filter user's tutoring sessions
    final filtered = appState.userSessions.where((session) {
      final isStudent = appState.currentUserId == session.studentId;
      final peerName = isStudent ? (session.tutorName ?? 'Tutor') : (session.studentName ?? 'Student');

      // Filter by status tab
      if (_selectedFilter == 'Active' && session.status.toLowerCase() != 'accepted') {
        return false;
      }
      if (_selectedFilter == 'Completed' && session.status.toLowerCase() != 'completed') {
        return false;
      }

      // Filter by search query
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchesPeer = peerName.toLowerCase().contains(query);
        final matchesSubject = session.subject.toLowerCase().contains(query);
        final matchesDesc = session.description.toLowerCase().contains(query);
        return matchesPeer || matchesSubject || matchesDesc;
      }

      return true;
    }).toList();

    // Keep 1 chat thread per peer under All/Active (prefer accepted -> pending -> latest)
    final List<TutoringSession> userSessions;
    if (_selectedFilter == 'Completed') {
      userSessions = filtered;
    } else {
      int rankStatus(String st) {
        switch (st.toLowerCase()) {
          case 'accepted':
            return 3;
          case 'pending':
            return 2;
          case 'completed':
            return 1;
          default:
            return 0;
        }
      }

      final byPeer = <String, TutoringSession>{};
      for (final s in filtered) {
        final isStudent = appState.currentUserId == s.studentId;
        final peerId = isStudent ? s.tutorId : s.studentId;
        final existing = byPeer[peerId];
        if (existing == null) {
          byPeer[peerId] = s;
        } else {
          final rNew = rankStatus(s.status);
          final rOld = rankStatus(existing.status);
          if (rNew > rOld || (rNew == rOld && s.scheduledAt.isAfter(existing.scheduledAt))) {
            byPeer[peerId] = s;
          }
        }
      }
      userSessions = byPeer.values.toList();
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkCanvas : AppColors.canvas,
      appBar: AqentraAppBar(
        title: 'Chats & Sessions',
        showMascotPrefix: false,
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
          // Search & Filter Header (Matches Feed & Peer Tutors canvas layout)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                // Search Input
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                  style: TextStyle(color: primaryTextColor, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search chats, peers, or subjects…',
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
                    fillColor: cardBg,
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

                // Filter Chips
                Row(
                  children: ['All', 'Active', 'Completed'].map((filter) {
                    final isSelected = _selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: Key('chat_filter_$filter'),
                        label: Text(filter),
                        selected: isSelected,
                        showCheckmark: false,
                        selectedColor: AppColors.blurple,
                        backgroundColor: cardBg,
                        labelStyle: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? Colors.white : primaryTextColor,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected ? AppColors.blurple : borderColor,
                          ),
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _selectedFilter = filter);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          // Chat Conversations List
          Expanded(
            child: userSessions.isEmpty
                ? _buildEmptyState(isDark)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: userSessions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final session = userSessions[index];
                      return _buildConversationCard(
                        context,
                        session: session,
                        appState: appState,
                        isDark: isDark,
                        cardBg: cardBg,
                        borderColor: borderColor,
                        primaryTextColor: primaryTextColor,
                        mutedTextColor: mutedTextColor,
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: AqentraBottomNav(
        currentIndex: 3, // Chats tab active
        unreadNotifications: appState.unreadNotificationCount,
        unreadChats: appState.unreadChatCount,
        onTap: _onBottomNavTapped,
        onAskTap: () => _navigateTo('/ask'),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.blurple.withValues(alpha: 0.2) : AppColors.blurpleLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 48,
                color: AppColors.blurple,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No conversations yet',
              style: AppTypography.titleLarge.copyWith(
                color: isDark ? AppColors.darkText : AppColors.obsidian,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Book a peer tutor or help a classmate with their study questions to unlock live chatting!',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: isDark ? AppColors.darkTextMuted : AppColors.slate,
              ),
            ),
            const SizedBox(height: 24),
            AqentraButton(
              key: const Key('inbox_explore_tutors_button'),
              label: 'Explore Campus Tutors',
              icon: Icons.school_outlined,
              variant: ButtonVariant.primary,
              onPressed: () => _navigateTo('/tutoring'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationCard(
    BuildContext context, {
    required TutoringSession session,
    required AppState appState,
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color primaryTextColor,
    required Color mutedTextColor,
  }) {
    final isStudent = appState.currentUserId == session.studentId;
    final peerId = isStudent ? session.tutorId : session.studentId;
    final peerName = isStudent ? (session.tutorName ?? 'Tutor') : (session.studentName ?? 'Student');
    final peerAvatar = appState.avatarForUser(
      peerId,
      fallback: isStudent ? session.tutorAvatar : session.studentAvatar,
    );
    final lastMessage = appState.getLastMessageForSession(session.id);
    final unreadCount = appState.getUnreadCountForSession(session.id);
    final isActive = appState.isPeerOnline(session.id, peerId) ||
        session.status.toLowerCase() == 'accepted';

    return HoverCard(
      child: InkWell(
        key: Key('chat_card_${session.id}'),
        onTap: () => _navigateTo('/chat/${session.id}'),
        borderRadius: BorderRadius.circular(AppColors.cardRadius),
        child: Container(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(AppColors.cardRadius),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar with online status dot
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AqentraAvatar(
                    imageUrl: peerAvatar,
                    name: peerName,
                    radius: 24,
                    equippedCosmetic: appState.cosmeticForUser(
                      isStudent ? session.tutorId : session.studentId,
                    ),
                  ),
                  if (isActive)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: AppColors.emerald,
                          shape: BoxShape.circle,
                          border: Border.all(color: cardBg, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),

              // Content: Name, Subject, Last message
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row: Peer name + Verified Badge + Timestamp
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            peerName,
                            style: AppTypography.titleMedium.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: primaryTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isStudent) ...[
                          const SizedBox(width: 4),
                          const VerifiedBadge(size: 15),
                        ],
                        const Spacer(),
                        if (lastMessage != null)
                          Text(
                            _formatTimeAgo(lastMessage.createdAt),
                            style: AppTypography.bodySmall.copyWith(
                              color: unreadCount > 0 ? AppColors.blurple : mutedTextColor,
                              fontWeight: unreadCount > 0 ? FontWeight.bold : FontWeight.w500,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Middle row: Subject Pill + Status Pill + Rate CTA
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SubjectPill(subject: session.subject, showPrefixHash: true),
                        StatusPill(
                          label: isActive ? 'Active' : session.status.toUpperCase(),
                          color: isActive ? AppColors.emerald : mutedTextColor,
                          backgroundColor: (isActive ? AppColors.emerald : mutedTextColor)
                              .withValues(alpha: isDark ? 0.18 : 0.1),
                        ),
                        if (session.status.toLowerCase() == 'completed' && isStudent)
                          session.isRated
                              ? Container(
                                  key: Key('inbox_rated_pill_${session.id}'),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.amber.withValues(alpha: isDark ? 0.2 : 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    'Rated ★ ${session.studentRating!.toStringAsFixed(1)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: isDark ? AppColors.amber : AppColors.amberDark,
                                    ),
                                  ),
                                )
                              : InkWell(
                                  key: Key('inbox_rate_btn_${session.id}'),
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => RateSessionSheet.show(context, session: session),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.amber,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text(
                                      'Rate ★',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.obsidian,
                                      ),
                                    ),
                                  ),
                                ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Bottom row: Last message preview + unread badge
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              if (lastMessage?.messageType == 'code') ...[
                                const Icon(Icons.code_rounded, size: 15, color: AppColors.blurple),
                                const SizedBox(width: 4),
                              ] else if (lastMessage?.messageType == 'material' &&
                                  lastMessage?.attachmentType == 'Image') ...[
                                const Icon(Icons.image_rounded, size: 15, color: AppColors.emerald),
                                const SizedBox(width: 4),
                              ] else if (lastMessage?.messageType == 'material') ...[
                                const Icon(Icons.attach_file_rounded, size: 15, color: AppColors.emerald),
                                const SizedBox(width: 4),
                              ],
                              Expanded(
                                child: Text(
                                  lastMessage != null
                                      ? (lastMessage.messageType == 'code'
                                          ? 'Shared code snippet'
                                          : (lastMessage.messageType == 'material'
                                              ? (lastMessage.attachmentType == 'Image'
                                                  ? 'Sent an image'
                                                  : (lastMessage.attachmentTitle ?? 'Shared study material'))
                                              : lastMessage.body))
                                      : session.description,
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: unreadCount > 0 ? primaryTextColor : mutedTextColor,
                                    fontWeight: unreadCount > 0 ? FontWeight.w600 : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (unreadCount > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.coral,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$unreadCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
