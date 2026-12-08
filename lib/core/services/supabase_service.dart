import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class SupabaseService {
  SupabaseService._();

  /// PostgREST embed string joining 3NF profile lookup & junction tables.
  static const String profileSelect =
      '*, profile_subjects(subject:subjects(name)), tutor_availability_days(day_of_week), tutor_supported_durations(duration_minutes)';

  static SupabaseClient? get client {
    if (!SupabaseConfig.isConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  static Future<void> initialize() async {
    if (SupabaseConfig.isConfigured) {
      try {
        // ignore: deprecated_member_use
        await Supabase.initialize(
          url: SupabaseConfig.supabaseUrl,
          // ignore: deprecated_member_use
          anonKey: SupabaseConfig.supabaseAnonKey,
        ).timeout(const Duration(seconds: 6));
      } catch (_) {
        // Allow app UI to boot and display offline/recovery UI even if network is down at startup.
      }
    }
  }

  /// Resolves or creates a normalized row in `public.subjects` and returns its UUID.
  static Future<String?> ensureSubjectId(
    SupabaseClient client,
    String subjectName,
  ) async {
    final clean = subjectName.trim();
    if (clean.isEmpty) return null;
    try {
      final res = await client.rpc(
        'ensure_subject',
        params: {'p_name': clean},
      );
      return res?.toString();
    } catch (_) {
      return null;
    }
  }

  /// Flattens 3NF PostgREST nested joins (`profile_subjects`,
  /// `tutor_availability_days`, `tutor_supported_durations`) into [Person.fromJson].
  static Map<String, dynamic> hydrateProfileJson(Map<String, dynamic> row) {
    final map = Map<String, dynamic>.from(row);

    if (map['subjects'] == null && map['profile_subjects'] is List) {
      map['subjects'] = (map['profile_subjects'] as List)
          .map((item) => (item is Map ? item['subject'] : null))
          .whereType<Map>()
          .map((s) => s['name']?.toString())
          .whereType<String>()
          .toList();
    }

    if (map['available_days'] == null &&
        map['tutor_availability_days'] is List) {
      map['available_days'] = (map['tutor_availability_days'] as List)
          .whereType<Map>()
          .map((d) => d['day_of_week']?.toString())
          .whereType<String>()
          .toList();
    }

    if (map['supported_durations'] == null &&
        map['tutor_supported_durations'] is List) {
      map['supported_durations'] = (map['tutor_supported_durations'] as List)
          .whereType<Map>()
          .map((d) => (d['duration_minutes'] as num?)?.toInt())
          .whereType<int>()
          .toList();
    }

    return map;
  }
}
