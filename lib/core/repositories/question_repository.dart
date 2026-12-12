import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/question_model.dart';
import '../../models/answer_model.dart';
import '../services/supabase_service.dart';

class QuestionRepository {
  final SupabaseClient? _client;

  QuestionRepository({SupabaseClient? client}) : _client = client ?? SupabaseService.client;

  bool get isConnected => _client != null;

  Future<List<Question>> fetchQuestions({
    String? subject,
    String? query,
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return [];
    try {
      final res = await _client
          .from('questions')
          .select(
            '*, subject_row:subjects!subject_id(name), attachments:question_attachments(file_url, sort_order), author:profiles!author_id(display_name, avatar_url, is_verified)',
          )
          .order('created_at', ascending: false);

      final currentUid = _client.auth.currentUser?.id;
      Set<String> likedIds = {};
      if (currentUid != null) {
        try {
          final likeRows = await _client
              .from('question_likes')
              .select('question_id')
              .eq('user_id', currentUid);
          likedIds = (likeRows as List)
              .map((r) => r['question_id']?.toString())
              .whereType<String>()
              .toSet();
        } catch (_) {}
      }

      final questions = (res as List).map((row) {
        final author = row['author'] as Map<String, dynamic>?;
        final subjectRow = row['subject_row'] as Map<String, dynamic>?;
        final map = Map<String, dynamic>.from(row);
        if (likedIds.contains(map['id']?.toString())) {
          map['is_liked'] = true;
        }
        if (subjectRow != null && subjectRow['name'] != null) {
          map['subject'] = subjectRow['name'];
        }
        if (row['attachments'] is List) {
          final sorted = List<Map<String, dynamic>>.from(
            (row['attachments'] as List).whereType<Map<String, dynamic>>(),
          )..sort(
              (a, b) => ((a['sort_order'] as num?)?.toInt() ?? 0).compareTo(
                (b['sort_order'] as num?)?.toInt() ?? 0,
              ),
            );
          map['image_urls'] = sorted
              .map((a) => a['file_url']?.toString())
              .whereType<String>()
              .toList();
        }
        if (author != null) {
          map['author_name'] = author['display_name'];
          map['author_avatar'] = author['avatar_url'];
          map['author_verified'] = author['is_verified'] ?? false;
        }
        return Question.fromJson(map);
      }).toList();

      if (subject != null && subject != 'All' && subject.isNotEmpty) {
        return questions.where((q) => q.subject == subject).toList();
      }
      return questions;
    } catch (_) {
      if (rethrowOnError) rethrow;
      return [];
    }
  }

  Future<Question?> createQuestion({
    required String title,
    required String body,
    required String subject,
    required String authorId,
    String? authorName,
    List<String> imageUrls = const [],
    bool isAnonymous = false,
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return null;
    try {
      final subjectId = await SupabaseService.ensureSubjectId(_client, subject);
      if (subjectId == null) return null;

      final res = await _client.from('questions').insert({
        'author_id': authorId,
        'title': title,
        'body': body,
        'subject_id': subjectId,
        'is_anonymous': isAnonymous,
      }).select().single();

      if (imageUrls.isNotEmpty) {
        final qId = res['id'] as String;
        await _client.from('question_attachments').insert([
          for (var i = 0; i < imageUrls.length; i++)
            {
              'question_id': qId,
              'file_url': imageUrls[i],
              'sort_order': i,
            },
        ]);
      }

      final map = Map<String, dynamic>.from(res);
      map['subject'] = subject;
      map['image_urls'] = imageUrls;
      map['author_name'] = authorName ?? 'You';
      return Question.fromJson(map);
    } catch (_) {
      if (rethrowOnError) rethrow;
      return null;
    }
  }

  Future<List<Answer>> fetchAnswers(String questionId) async {
    if (_client == null) return [];
    try {
      final res = await _client
          .from('answers')
          .select('*, author:profiles!author_id(display_name, avatar_url, is_verified)')
          .eq('question_id', questionId)
          .order('is_best', ascending: false)
          .order('like_count', ascending: false);

      return (res as List).map((row) {
        final author = row['author'] as Map<String, dynamic>?;
        final map = Map<String, dynamic>.from(row);
        if (author != null) {
          map['author_name'] = author['display_name'];
          map['author_avatar'] = author['avatar_url'];
          map['author_verified'] = author['is_verified'] ?? false;
        }
        return Answer.fromJson(map);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Answer>> fetchAllAnswers({int limit = 250}) async {
    if (_client == null) return [];
    try {
      final res = await _client
          .from('answers')
          .select('*, author:profiles!author_id(display_name, avatar_url, is_verified)')
          .order('created_at', ascending: false)
          .limit(limit);

      return (res as List).map((row) {
        final author = row['author'] as Map<String, dynamic>?;
        final map = Map<String, dynamic>.from(row);
        if (author != null) {
          map['author_name'] = author['display_name'];
          map['author_avatar'] = author['avatar_url'];
          map['author_verified'] = author['is_verified'] ?? false;
        }
        return Answer.fromJson(map);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  void Function()? subscribeToFeed({
    void Function(Question question)? onQuestionAdded,
    void Function(Answer answer)? onAnswerAdded,
  }) {
    final client = _client;
    if (client == null) return null;
    final channel = client.channel('public:feed_live');
    if (onQuestionAdded != null) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'questions',
        callback: (payload) {
          final record = payload.newRecord;
          if (record.isEmpty) return;
          try {
            onQuestionAdded(Question.fromJson(record));
          } catch (_) {}
        },
      );
    }
    if (onAnswerAdded != null) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'answers',
        callback: (payload) {
          final record = payload.newRecord;
          if (record.isEmpty) return;
          try {
            onAnswerAdded(Answer.fromJson(record));
          } catch (_) {}
        },
      );
    }
    channel.subscribe();
    return () => client.removeChannel(channel);
  }

  Future<Answer?> postAnswer({
    required String questionId,
    required String authorId,
    required String authorName,
    required String body,
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return null;
    try {
      final res = await _client.from('answers').insert({
        'question_id': questionId,
        'author_id': authorId,
        'body': body,
      }).select().single();

      final map = Map<String, dynamic>.from(res);
      map['author_name'] = authorName;
      return Answer.fromJson(map);
    } catch (_) {
      if (rethrowOnError) rethrow;
      return null;
    }
  }

  Future<bool> toggleQuestionLike(String questionId, String userId) async {
    if (_client == null) return false;
    try {
      final res = await _client.rpc('toggle_question_like', params: {
        'q_id': questionId,
        'u_id': userId,
      });
      return res as bool? ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> toggleAnswerLike(String answerId, String userId) async {
    if (_client == null) return false;
    try {
      final res = await _client.rpc('toggle_answer_like', params: {
        'a_id': answerId,
        'u_id': userId,
      });
      return res as bool? ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> incrementViewCount(String questionId, int nextViewCount) async {
    if (_client == null) return;
    try {
      await _client.rpc('increment_question_view', params: {'q_id': questionId});
    } catch (_) {
      try {
        await _client
            .from('questions')
            .update({'view_count': nextViewCount})
            .eq('id', questionId);
      } catch (_) {}
    }
  }

  Future<bool> deleteQuestion(String questionId) async {
    if (_client == null) return false;
    try {
      await _client.from('questions').delete().eq('id', questionId);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateQuestion({
    required String questionId,
    required String title,
    required String body,
    String? subject,
  }) async {
    if (_client == null) return false;
    try {
      final updates = <String, dynamic>{
        'title': title,
        'body': body,
      };
      if (subject != null) {
        final subjId = await SupabaseService.ensureSubjectId(_client, subject);
        if (subjId != null) updates['subject_id'] = subjId;
      }
      await _client.from('questions').update(updates).eq('id', questionId);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateAnswer({
    required String answerId,
    required String body,
  }) async {
    if (_client == null) return false;
    try {
      await _client.from('answers').update({'body': body}).eq('id', answerId);
      return true;
    } catch (_) {
      return false;
    }
  }
}
