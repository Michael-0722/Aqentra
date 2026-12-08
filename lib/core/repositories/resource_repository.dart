import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/resource_model.dart';
import '../services/supabase_service.dart';

class ResourceRepository {
  final SupabaseClient? _client;

  ResourceRepository({SupabaseClient? client}) : _client = client ?? SupabaseService.client;

  bool get isConnected => _client != null;

  Future<List<StudyResource>> fetchResources({
    String? subject,
    String? resourceType,
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return [];
    try {
      var builder = _client
          .from('study_resources')
          .select('*, subject_row:subjects!subject_id(name), uploader:profiles!uploader_id(display_name)');

      if (resourceType != null && resourceType != 'All' && resourceType.isNotEmpty) {
        builder = builder.eq('resource_type', resourceType);
      }

      final res = await builder.order('download_count', ascending: false);
      final items = (res as List).map((row) {
        final uploader = row['uploader'] as Map<String, dynamic>?;
        final subjectRow = row['subject_row'] as Map<String, dynamic>?;
        final map = Map<String, dynamic>.from(row);
        if (subjectRow != null && subjectRow['name'] != null) {
          map['subject'] = subjectRow['name'];
        }
        if (uploader != null) map['uploader_name'] = uploader['display_name'];
        return StudyResource.fromJson(map);
      }).toList();

      if (subject != null && subject != 'All' && subject.isNotEmpty) {
        return items.where((r) => r.subject == subject).toList();
      }
      return items;
    } catch (_) {
      if (rethrowOnError) rethrow;
      return [];
    }
  }

  Future<StudyResource?> uploadResource({
    required String uploaderId,
    required String uploaderName,
    required String title,
    required String subject,
    required String resourceType,
    required String fileUrl,
  }) async {
    if (_client == null) return null;
    try {
      final subjectId = await SupabaseService.ensureSubjectId(_client, subject);
      if (subjectId == null) return null;

      final res = await _client.from('study_resources').insert({
        'uploader_id': uploaderId,
        'title': title,
        'subject_id': subjectId,
        'resource_type': resourceType,
        'file_url': fileUrl,
      }).select().single();

      final map = Map<String, dynamic>.from(res);
      map['subject'] = subject;
      map['uploader_name'] = uploaderName;
      return StudyResource.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> incrementDownloadCount(String resourceId) async {
    if (_client == null) return;
    try {
      await _client.rpc('increment_resource_downloads', params: {'res_id': resourceId});
    } catch (_) {
      // Fallback direct update
      try {
        final res = await _client.from('study_resources').select('download_count').eq('id', resourceId).single();
        final current = (res['download_count'] as num?)?.toInt() ?? 0;
        await _client.from('study_resources').update({'download_count': current + 1}).eq('id', resourceId);
      } catch (_) {}
    }
  }
}
