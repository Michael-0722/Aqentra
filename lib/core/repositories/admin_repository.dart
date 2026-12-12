import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/admin_model.dart';
import '../../models/person_model.dart';
import '../services/supabase_service.dart';

class AdminRepository {
  final SupabaseClient? _client;

  AdminRepository({SupabaseClient? client})
      : _client = client ?? SupabaseService.client;

  bool get isConnected => _client != null;

  Future<List<TutorApplication>> fetchTutorApplications({
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return [];
    try {
      final res = await _client
          .from('tutor_applications')
          .select(
            '*, applicant:profiles!applicant_id(display_name, email), app_subjects:tutor_application_subjects(subject:subjects(name))',
          )
          .order('submitted_at', ascending: false);

      return (res as List).map((row) {
        final applicant = row['applicant'] as Map<String, dynamic>?;
        final appSubjects = row['app_subjects'] as List<dynamic>? ?? const [];
        final subjectNames = appSubjects
            .whereType<Map<String, dynamic>>()
            .map((e) => (e['subject'] as Map<String, dynamic>?)?['name']?.toString())
            .whereType<String>()
            .toList();

        return TutorApplication(
          id: row['id']?.toString() ?? '',
          userId: row['applicant_id']?.toString() ?? '',
          userName: applicant?['display_name']?.toString() ?? 'Campus Applicant',
          userEmail: applicant?['email']?.toString(),
          subjects: subjectNames,
          experience: row['reviewer_notes']?.toString() ?? 'Tutor verification request',
          proofUrl: row['transcript_url']?.toString(),
          status: row['status']?.toString() ?? 'pending',
          createdAt: DateTime.tryParse(row['submitted_at']?.toString() ?? '') ??
              DateTime.now(),
        );
      }).toList();
    } catch (_) {
      if (rethrowOnError) rethrow;
      return [];
    }
  }

  Future<List<ReportItem>> fetchReports({bool rethrowOnError = false}) async {
    if (_client == null) return [];
    try {
      final res = await _client
          .from('reports')
          .select('*, reporter:profiles!reporter_id(display_name)')
          .order('created_at', ascending: false);

      final rows = (res as List).whereType<Map<String, dynamic>>().toList();
      final questionIds = rows
          .where((r) => r['target_type']?.toString() == 'question')
          .map((r) => r['target_id']?.toString())
          .whereType<String>()
          .toSet()
          .toList();
      final answerIds = rows
          .where((r) => r['target_type']?.toString() == 'answer')
          .map((r) => r['target_id']?.toString())
          .whereType<String>()
          .toSet()
          .toList();

      final Map<String, String> targetPreviews = {};
      if (questionIds.isNotEmpty) {
        try {
          final qRows = await _client
              .from('questions')
              .select('id, title, body')
              .inFilter('id', questionIds);
          for (final q in (qRows as List).whereType<Map<String, dynamic>>()) {
            final qId = q['id']?.toString();
            final title = q['title']?.toString().trim() ?? '';
            final body = q['body']?.toString().trim() ?? '';
            if (qId != null) {
              targetPreviews['question:$qId'] =
                  body.isNotEmpty ? '$title: $body' : title;
            }
          }
        } catch (_) {}
      }
      if (answerIds.isNotEmpty) {
        try {
          final aRows = await _client
              .from('answers')
              .select('id, body')
              .inFilter('id', answerIds);
          for (final a in (aRows as List).whereType<Map<String, dynamic>>()) {
            final aId = a['id']?.toString();
            final body = a['body']?.toString().trim() ?? '';
            if (aId != null && body.isNotEmpty) {
              targetPreviews['answer:$aId'] = body;
            }
          }
        } catch (_) {}
      }

      return rows.map((row) {
        final reporter = row['reporter'] as Map<String, dynamic>?;
        final targetType = row['target_type']?.toString() ?? 'question';
        final targetId = row['target_id']?.toString() ?? '';
        return ReportItem(
          id: row['id']?.toString() ?? '',
          reporterId: row['reporter_id']?.toString() ?? '',
          reporterName: reporter?['display_name']?.toString() ?? 'Campus Member',
          targetType: targetType,
          targetId: targetId,
          targetPreview: targetPreviews['$targetType:$targetId'],
          reason: row['reason']?.toString() ?? '',
          status: row['status']?.toString() ?? 'pending',
          createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ??
              DateTime.now(),
        );
      }).toList();
    } catch (_) {
      if (rethrowOnError) rethrow;
      return [];
    }
  }

  Future<List<Person>> fetchAllUsers({bool rethrowOnError = false}) async {
    if (_client == null) return [];
    try {
      final res = await _client
          .from('profiles')
          .select()
          .order('created_at', ascending: false);
      return (res as List)
          .whereType<Map<String, dynamic>>()
          .map(Person.fromJson)
          .toList();
    } catch (_) {
      if (rethrowOnError) rethrow;
      return [];
    }
  }

  Future<void> submitApplication({
    required String applicantId,
    required List<String> subjects,
    required String experience,
    String? proofUrl,
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return;
    try {
      final inserted = await _client
          .from('tutor_applications')
          .insert({
            'applicant_id': applicantId,
            'transcript_url': proofUrl ?? '',
            'id_card_url': proofUrl ?? '',
            'reviewer_notes': experience,
            'status': 'pending',
          })
          .select('id')
          .single();

      final appId = inserted['id']?.toString();
      if (appId != null) {
        for (final subj in subjects) {
          final subjId = await SupabaseService.ensureSubjectId(_client, subj);
          if (subjId != null) {
            await _client.from('tutor_application_subjects').insert({
              'application_id': appId,
              'subject_id': subjId,
            });
          }
        }
      }
      await _client
          .from('profiles')
          .update({'is_tutor_pending': true})
          .eq('id', applicantId);
    } catch (_) {
      if (rethrowOnError) rethrow;
    }
  }

  Future<void> approveApplication(
    String appId,
    String applicantId, {
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return;
    try {
      await _client
          .from('tutor_applications')
          .update({
            'status': 'approved',
            'reviewed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', appId);
      await _client
          .from('profiles')
          .update({
            'is_tutor': true,
            'is_verified': true,
            'is_tutor_pending': false,
          })
          .eq('id', applicantId);
    } catch (_) {
      if (rethrowOnError) rethrow;
    }
  }

  Future<void> rejectApplication(
    String appId,
    String applicantId, {
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return;
    try {
      await _client
          .from('tutor_applications')
          .update({
            'status': 'rejected',
            'reviewed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', appId);
      await _client
          .from('profiles')
          .update({'is_tutor_pending': false})
          .eq('id', applicantId);
    } catch (_) {
      if (rethrowOnError) rethrow;
    }
  }

  Future<void> submitReport({
    required String reporterId,
    required String targetType,
    required String targetId,
    required String reason,
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return;
    try {
      await _client.from('reports').insert({
        'reporter_id': reporterId,
        'target_type': targetType,
        'target_id': targetId,
        'reason': reason,
        'status': 'pending',
      });
    } catch (_) {
      if (rethrowOnError) rethrow;
    }
  }

  Future<void> updateReportStatus(
    String reportId,
    String status, {
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return;
    try {
      await _client
          .from('reports')
          .update({'status': status})
          .eq('id', reportId);
    } catch (_) {
      if (rethrowOnError) rethrow;
    }
  }

  Future<void> deleteReportedTarget(
    String targetType,
    String targetId, {
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return;
    try {
      if (targetType == 'question') {
        await _client.from('questions').delete().eq('id', targetId);
      } else if (targetType == 'answer') {
        await _client.from('answers').delete().eq('id', targetId);
      }
    } catch (_) {
      if (rethrowOnError) rethrow;
    }
  }

  Future<void> setModeratorRole(
    String userId,
    bool isModerator, {
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return;
    try {
      await _client
          .from('profiles')
          .update({'is_moderator': isModerator})
          .eq('id', userId);
    } catch (_) {
      if (rethrowOnError) rethrow;
    }
  }

  Future<void> setQuestionFlagStatus(
    String questionId, {
    required bool isFlagged,
    required int flagCount,
  }) async {
    if (_client == null) return;
    try {
      await _client
          .from('questions')
          .update({'is_flagged': isFlagged, 'flag_count': flagCount})
          .eq('id', questionId);
    } catch (_) {}
  }
}
