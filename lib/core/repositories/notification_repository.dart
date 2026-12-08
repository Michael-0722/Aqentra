import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/notification_model.dart';
import '../services/supabase_service.dart';

class NotificationRepository {
  final SupabaseClient? _client;
  RealtimeChannel? _notificationChannel;

  NotificationRepository({SupabaseClient? client}) : _client = client ?? SupabaseService.client;

  bool get isConnected => _client != null;

  Future<List<AppNotification>> fetchNotifications(String userId) async {
    if (_client == null) return [];
    try {
      final res = await _client
          .from('notifications')
          .select()
          .eq('recipient_id', userId)
          .order('created_at', ascending: false);

      return (res as List).map((row) => AppNotification.fromJson(row)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> markAsRead(String notificationId) async {
    if (_client == null) return;
    try {
      await _client.from('notifications').update({'is_read': true}).eq('id', notificationId);
    } catch (_) {}
  }

  Future<void> markAllAsRead(String userId) async {
    if (_client == null) return;
    try {
      await _client.from('notifications').update({'is_read': true}).eq('recipient_id', userId);
    } catch (_) {}
  }

  RealtimeChannel? subscribeToNotifications({
    required String userId,
    required void Function(AppNotification notification) onNotificationReceived,
  }) {
    if (_client == null) return null;
    try {
      if (_notificationChannel != null) {
        return _notificationChannel;
      }
      final channel = _client.channel('user_notifs:$userId');
      channel.onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'notifications',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'recipient_id',
          value: userId,
        ),
        callback: (payload) {
          try {
            final notif = AppNotification.fromJson(payload.newRecord);
            onNotificationReceived(notif);
          } catch (_) {}
        },
      );
      channel.subscribe();
      _notificationChannel = channel;
      return channel;
    } catch (_) {
      return null;
    }
  }

  Future<void> unsubscribeNotifications() async {
    if (_notificationChannel != null && _client != null) {
      try {
        await _client.removeChannel(_notificationChannel!);
      } catch (_) {}
      _notificationChannel = null;
    }
  }
}
