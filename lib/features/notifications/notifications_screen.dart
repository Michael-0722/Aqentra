import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/aqentra_avatar.dart';
import '../../core/widgets/aqentra_bottom_nav.dart';
import '../../models/notification_model.dart';
import '../../state/app_state.dart';

class NotificationsScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;

  const NotificationsScreen({
    super.key,
    this.onNavigate,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _selectedTab = 'All';
  final List<String> _tabs = ['All', 'Answers', 'Tutoring'];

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
        _navigateTo('/messages');
        break;
    }
  }

  String _formatNotificationText(AppNotification notif) {
    switch (notif.type.toLowerCase()) {
      case 'answer':
        return 'answered your question';
      case 'tutoring':
        return 'accepted your tutoring session request';
      case 'upvote':
        return 'upvoted your question';
      default:
        return 'interacted with your campus activity';
    }
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }

  void _handleTapNotification(AppState appState, AppNotification notif) {
    appState.markNotificationRead(notif.id);

    if (notif.payload.containsKey('question_id')) {
      _navigateTo('/question/${notif.payload['question_id']}');
    } else if (notif.payload.containsKey('session_id')) {
      _navigateTo('/chat/${notif.payload['session_id']}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AqentraScope.of(context);

    final userNotifications = appState.notifications
        .where((n) => n.recipientId == appState.currentUserId)
        .toList();

    final filtered = userNotifications.where((n) {
      if (_selectedTab == 'Answers') {
        return n.type == 'answer' || n.type == 'upvote';
      } else if (_selectedTab == 'Tutoring') {
        return n.type == 'tutoring' || n.type == 'session';
      }
      return true;
    }).toList();

    final unreadCount = userNotifications.where((n) => !n.isRead).length;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.cardBg,
        elevation: 0,
        title: Text(
          'Notifications',
          style: AppTypography.titleLarge.copyWith(fontSize: 20),
        ),
        actions: [
          TextButton(
            key: const Key('mark_all_read_button'),
            onPressed: unreadCount > 0 ? () => appState.markAllNotificationsRead() : null,
            child: Text(
              'Mark all read',
              style: AppTypography.bodySmall.copyWith(
                color: unreadCount > 0 ? AppColors.blurple : AppColors.slateLight,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Filter Tabs
          Container(
            color: AppColors.cardBg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: _tabs.map((tab) {
                final isSelected = _selectedTab == tab;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: Key('notif_tab_$tab'),
                    label: Text(tab),
                    selected: isSelected,
                    selectedColor: AppColors.blurple,
                    backgroundColor: AppColors.canvas,
                    labelStyle: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? Colors.white : AppColors.obsidian,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? AppColors.blurple : AppColors.slateLight,
                      ),
                    ),
                    onSelected: (val) {
                      if (val) setState(() => _selectedTab = tab);
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          // Notifications List or Empty State
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_none_rounded,
                          size: 56,
                          color: AppColors.slate.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "You're all caught up!",
                          style: AppTypography.titleMedium.copyWith(color: AppColors.slate),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'No new notifications in this section.',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final notif = filtered[index];
                      return InkWell(
                        key: Key('notif_item_${notif.id}'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _handleTapNotification(appState, notif),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: notif.isRead
                                ? AppColors.cardBg
                                : AppColors.blurpleLight.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: notif.isRead
                                  ? AppColors.slateLight.withValues(alpha: 0.7)
                                  : AppColors.blurple.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              AqentraAvatar(
                                name: notif.actorName,
                                imageUrl: notif.actorAvatar,
                                radius: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${notif.actorName} ${_formatNotificationText(notif)}',
                                      style: TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: 14,
                                        fontWeight: notif.isRead ? FontWeight.normal : FontWeight.w600,
                                        color: AppColors.obsidian,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _formatTimeAgo(notif.createdAt),
                                      style: AppTypography.bodySmall.copyWith(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              if (!notif.isRead) ...[
                                const SizedBox(width: 8),
                                Container(
                                  key: Key('unread_dot_${notif.id}'),
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: AppColors.blurple,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: AqentraBottomNav(
        currentIndex: -1,
        onTap: _onBottomNavTapped,
        unreadNotifications: unreadCount,
        unreadChats: appState.unreadChatCount,
        onAskTap: () => _navigateTo('/ask'),
      ),
    );
  }
}
