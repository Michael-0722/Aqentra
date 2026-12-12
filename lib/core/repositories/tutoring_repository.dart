import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/person_model.dart';
import '../../models/tutoring_model.dart';
import '../../models/chat_message_model.dart';
import '../services/supabase_service.dart';

class TutoringRepository {
  final SupabaseClient? _client;
  final Map<String, RealtimeChannel> _activeChannels = {};

  TutoringRepository({SupabaseClient? client}) : _client = client ?? SupabaseService.client;

  bool get isConnected => _client != null;

  Future<List<Person>> fetchTutors({
    String? subject,
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return [];
    try {
      final res = await _client
          .from('profiles')
          .select(SupabaseService.profileSelect)
          .eq('is_tutor', true)
          .order('rating', ascending: false);

      final tutors = (res as List)
          .map((row) => Person.fromJson(SupabaseService.hydrateProfileJson(Map<String, dynamic>.from(row))))
          .toList();

      if (subject != null && subject != 'All' && subject.isNotEmpty) {
        return tutors.where((t) => t.subjects.contains(subject)).toList();
      }
      return tutors;
    } catch (_) {
      if (rethrowOnError) rethrow;
      return [];
    }
  }

  Future<TutoringSession?> requestSession({
    required String tutorId,
    required String studentId,
    required String subject,
    required DateTime scheduledAt,
    String description = '',
    int durationMinutes = 60,
    double hourlyRate = 0.0,
    double feePercent = 15.0,
    String paymentMethod = 'Wallet',
  }) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('book_tutoring_session', params: {
        'p_tutor_id': tutorId,
        'p_subject': subject,
        'p_description': description,
        'p_scheduled_at': scheduledAt.toIso8601String(),
        'p_duration_minutes': durationMinutes,
        'p_payment_method': paymentMethod,
      });
      if (res is Map<String, dynamic>) {
        final map = Map<String, dynamic>.from(res);
        map['subject'] ??= subject;
        return TutoringSession.fromJson(map);
      }
      return null;
    } catch (_) {
      try {
        final subjectId = await SupabaseService.ensureSubjectId(_client, subject);
        if (subjectId == null) return null;

        final totalAmount = ((hourlyRate * (durationMinutes / 60.0)) * 100).roundToDouble() / 100;
        final res = await _client.from('tutoring_sessions').insert({
          'tutor_id': tutorId,
          'student_id': studentId,
          'subject_id': subjectId,
          'description': description,
          'scheduled_at': scheduledAt.toIso8601String(),
          'duration_minutes': durationMinutes,
          'hourly_rate': hourlyRate,
          'fee_percent': feePercent,
          'payment_status': totalAmount > 0 ? 'held_in_escrow' : 'free',
          'status': 'pending',
        }).select().single();

        final map = Map<String, dynamic>.from(res);
        map['subject'] = subject;
        return TutoringSession.fromJson(map);
      } catch (_) {
        return null;
      }
    }
  }

  Future<TutoringSession?> acceptSession(String sessionId) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('accept_tutoring_session', params: {
        'p_session_id': sessionId,
      });
      if (res is Map<String, dynamic>) {
        return TutoringSession.fromJson(res);
      }
      return null;
    } catch (_) {
      try {
        final res = await _client
            .from('tutoring_sessions')
            .update({'status': 'accepted'})
            .eq('id', sessionId)
            .select()
            .single();
        return TutoringSession.fromJson(res);
      } catch (_) {
        return null;
      }
    }
  }

  Future<TutoringSession?> rescheduleSession(
    String sessionId,
    DateTime newScheduledAt,
  ) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('reschedule_tutoring_session', params: {
        'p_session_id': sessionId,
        'p_new_scheduled_at': newScheduledAt.toIso8601String(),
      });
      if (res is Map<String, dynamic>) {
        return TutoringSession.fromJson(res);
      }
      return null;
    } catch (_) {
      try {
        final res = await _client
            .from('tutoring_sessions')
            .update({'scheduled_at': newScheduledAt.toIso8601String()})
            .eq('id', sessionId)
            .select()
            .single();
        return TutoringSession.fromJson(res);
      } catch (_) {
        return null;
      }
    }
  }

  Future<List<({DateTime scheduledAt, int durationMinutes})>> fetchTutorBusySlots(
    String tutorId, {
    DateTime? from,
    DateTime? to,
  }) async {
    if (_client == null) return const [];
    try {
      final res = await _client.rpc('get_tutor_busy_slots', params: {
        'p_tutor_id': tutorId,
        if (from != null) 'p_from': from.toIso8601String(),
        if (to != null) 'p_to': to.toIso8601String(),
      });
      if (res is List) {
        return res
            .whereType<Map>()
            .map((row) {
              final dt = DateTime.tryParse(row['scheduled_at']?.toString() ?? '')?.toLocal();
              final dur = (row['duration_minutes'] as num?)?.toInt() ?? 60;
              if (dt == null) return null;
              return (scheduledAt: dt, durationMinutes: dur);
            })
            .whereType<({DateTime scheduledAt, int durationMinutes})>()
            .toList();
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }

  Future<TutoringSession?> completeSession(String sessionId) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('complete_tutoring_session', params: {
        'p_session_id': sessionId,
      });
      if (res is Map<String, dynamic>) {
        return TutoringSession.fromJson(res);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<TutoringSession?> declineOrCancelSession(
    String sessionId, {
    bool declined = false,
  }) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('decline_or_cancel_session', params: {
        'p_session_id': sessionId,
        'p_declined': declined,
      });
      if (res is Map<String, dynamic>) {
        return TutoringSession.fromJson(res);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<TutoringSession?> submitRating({
    required String sessionId,
    required double rating,
    String? comment,
  }) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('submit_session_rating', params: {
        'p_session_id': sessionId,
        'p_rating': rating,
        'p_comment': comment,
      });
      if (res is Map<String, dynamic>) {
        return TutoringSession.fromJson(res);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<TutoringSession>> fetchUserSessions(
    String userId, {
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return [];
    try {
      final res = await _client
          .from('tutoring_sessions')
          .select(
            '*, subject_row:subjects!subject_id(name), review:session_reviews(rating, comment, created_at), tutor:profiles!tutor_id(display_name, avatar_url), student:profiles!student_id(display_name, avatar_url)',
          )
          .or('tutor_id.eq.$userId,student_id.eq.$userId')
          .order('scheduled_at', ascending: false);

      return (res as List).map((row) {
        final tutor = row['tutor'] as Map<String, dynamic>?;
        final student = row['student'] as Map<String, dynamic>?;
        final subjectRow = row['subject_row'] as Map<String, dynamic>?;
        final reviewRaw = row['review'];
        final review = reviewRaw is List && reviewRaw.isNotEmpty
            ? reviewRaw.first as Map<String, dynamic>?
            : (reviewRaw is Map<String, dynamic> ? reviewRaw : null);

        final map = Map<String, dynamic>.from(row);
        if (subjectRow != null && subjectRow['name'] != null) {
          map['subject'] = subjectRow['name'];
        }
        if (tutor != null) map['tutor_name'] = tutor['display_name'];
        if (student != null) map['student_name'] = student['display_name'];
        if (review != null) {
          map['student_rating'] = review['rating'];
          map['review_comment'] = review['comment'];
          map['rated_at'] = review['created_at'];
        }
        return TutoringSession.fromJson(map);
      }).toList();
    } catch (_) {
      if (rethrowOnError) rethrow;
      return [];
    }
  }

  Future<List<ChatMessage>> fetchChatMessages(String sessionId) async {
    if (_client == null) return [];
    try {
      final res = await _client
          .from('chat_messages')
          .select('*, sender:profiles!sender_id(display_name, avatar_url)')
          .eq('session_id', sessionId)
          .order('created_at', ascending: true);

      return (res as List).map((row) {
        final sender = row['sender'] as Map<String, dynamic>?;
        final map = Map<String, dynamic>.from(row);
        if (sender != null) map['sender_name'] = sender['display_name'];
        return ChatMessage.fromJson(map);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<ChatMessage?> sendMessage({
    required String sessionId,
    required String senderId,
    required String text,
    String messageType = 'text',
    bool isCodeSnippet = false,
    String? codeSnippet,
    String? language,
    String? attachmentTitle,
    String? attachmentType,
    String? attachmentUrl,
    String? replyToMessageId,
    String? replyToSenderName,
    String? replyToBody,
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return null;
    try {
      final res = await _client.from('chat_messages').insert({
        'session_id': sessionId,
        'sender_id': senderId,
        'text': text,
        'message_type': messageType,
        'is_code_snippet': isCodeSnippet || messageType == 'code',
        'code_snippet': codeSnippet,
        'language': language ?? 'dart',
        'status': 'delivered',
        if (attachmentTitle != null) 'attachment_title': attachmentTitle,
        if (attachmentType != null) 'attachment_type': attachmentType,
        if (attachmentUrl != null) 'attachment_url': attachmentUrl,
        if (replyToMessageId != null) 'reply_to_message_id': replyToMessageId,
        if (replyToSenderName != null) 'reply_to_sender_name': replyToSenderName,
        if (replyToBody != null) 'reply_to_body': replyToBody,
      }).select().single();

      return ChatMessage.fromJson(res);
    } catch (_) {
      if (rethrowOnError) rethrow;
      return null;
    }
  }

  Future<ChatMessage?> editMessage({
    required String messageId,
    required String senderId,
    required String newText,
  }) async {
    if (_client == null) return null;
    try {
      final res = await _client
          .from('chat_messages')
          .update({
            'text': newText,
            'is_edited': true,
            'edited_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', messageId)
          .eq('sender_id', senderId)
          .select()
          .single();
      return ChatMessage.fromJson(res);
    } catch (_) {
      return null;
    }
  }

  Future<ChatMessage?> markAttachmentHelpful(String messageId) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('mark_attachment_helpful', params: {
        'p_message_id': messageId,
      });
      if (res is Map<String, dynamic>) {
        return ChatMessage.fromJson(res);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> markSessionMessagesSeen({
    required String sessionId,
    required String viewerId,
  }) async {
    if (_client == null) return;
    try {
      await _client
          .from('chat_messages')
          .update({
            'status': 'seen',
            'seen_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('session_id', sessionId)
          .neq('sender_id', viewerId)
          .neq('status', 'seen');
    } catch (_) {}
  }

  RealtimeChannel? subscribeToChatMessages({
    required String sessionId,
    required void Function(ChatMessage message) onMessageReceived,
    void Function(ChatMessage message)? onMessageUpdated,
    void Function(String userId, bool isTyping)? onTypingChange,
    void Function(List<String> onlineUserIds)? onPresenceChange,
  }) {
    if (_client == null) return null;
    try {
      if (_activeChannels.containsKey(sessionId)) {
        return _activeChannels[sessionId];
      }

      final channel = _client.channel('chat:$sessionId');

      // 1. Live message ingestion
      channel.onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'chat_messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'session_id',
          value: sessionId,
        ),
        callback: (payload) {
          try {
            final msg = ChatMessage.fromJson(payload.newRecord);
            onMessageReceived(msg);
          } catch (_) {}
        },
      );

      // 1b. Live seen/delivered status updates
      if (onMessageUpdated != null) {
        channel.onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'chat_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'session_id',
            value: sessionId,
          ),
          callback: (payload) {
            try {
              final msg = ChatMessage.fromJson(payload.newRecord);
              onMessageUpdated(msg);
            } catch (_) {}
          },
        );
      }

      // 2. Typing indicator broadcast
      if (onTypingChange != null) {
        channel.onBroadcast(
          event: 'typing',
          callback: (payload) {
            try {
              final uid = payload['user_id'] as String?;
              final isTyping = payload['is_typing'] as bool? ?? false;
              if (uid != null) {
                onTypingChange(uid, isTyping);
              }
            } catch (_) {}
          },
        );
      }

      // 3. Online presence sync
      if (onPresenceChange != null) {
        channel.onPresenceSync((_) {
          try {
            final presenceState = channel.presenceState();
            final userIds = <String>{};
            for (final presence in presenceState) {
              for (final p in presence.presences) {
                final uid = p.payload['user_id'] as String?;
                if (uid != null) userIds.add(uid);
              }
            }
            onPresenceChange(userIds.toList());
          } catch (_) {}
        });
      }

      channel.subscribe();
      _activeChannels[sessionId] = channel;
      return channel;
    } catch (_) {
      return null;
    }
  }

  Future<void> sendTypingIndicator({
    required String sessionId,
    required String userId,
    required bool isTyping,
  }) async {
    final channel = _activeChannels[sessionId];
    if (channel == null) return;
    try {
      await channel.sendBroadcastMessage(
        event: 'typing',
        payload: {
          'user_id': userId,
          'is_typing': isTyping,
        },
      );
    } catch (_) {}
  }

  Future<void> trackPresence({
    required String sessionId,
    required String userId,
  }) async {
    final channel = _activeChannels[sessionId];
    if (channel == null) return;
    try {
      await channel.track({
        'user_id': userId,
        'online_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<void> unsubscribeFromChat(String sessionId) async {
    final channel = _activeChannels.remove(sessionId);
    if (channel != null && _client != null) {
      try {
        await _client.removeChannel(channel);
      } catch (_) {}
    }
  }
}
