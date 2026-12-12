import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/person_model.dart';
import '../services/supabase_service.dart';

class AuthRepository {
  final SupabaseClient? _client;

  AuthRepository({SupabaseClient? client}) : _client = client ?? SupabaseService.client;

  bool get isConnected => _client != null;

  static final RegExp _emailFormatRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static bool isValidEmailFormat(String email) {
    return _emailFormatRegex.hasMatch(email.trim());
  }

  static bool isUmindanaoEmail(String email) {
    final normalized = email.trim().toLowerCase();
    final parts = normalized.split('@');
    return parts.length == 2 &&
        parts[0].isNotEmpty &&
        parts[1] == 'umindanao.edu.ph';
  }

  User? get currentAuthUser => _client?.auth.currentUser;

  Future<AuthResponse?> signUp({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
    String? displayName,
    String? schoolName,
    String? academicLevel,
  }) async {
    if (_client == null) return null;
    if (!isUmindanaoEmail(email)) {
      throw const AuthException(
        'Please use a valid University of Mindanao email (@umindanao.edu.ph).',
      );
    }
    var resolvedFirst = firstName?.trim() ?? '';
    var resolvedLast = lastName?.trim() ?? '';
    final fallbackFull = displayName?.trim() ?? '';
    if (resolvedFirst.isEmpty && resolvedLast.isEmpty && fallbackFull.isNotEmpty) {
      final split = Person.splitFullName(fallbackFull);
      resolvedFirst = split.$1;
      resolvedLast = split.$2;
    }
    final resolvedDisplay = [resolvedFirst, resolvedLast]
        .where((s) => s.isNotEmpty)
        .join(' ');

    return await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'first_name': resolvedFirst,
        'last_name': resolvedLast,
        'display_name': resolvedDisplay.isNotEmpty ? resolvedDisplay : fallbackFull,
        'school_name': schoolName?.trim() ?? 'UM • Campus',
        'academic_level': academicLevel ?? '1st Year',
      },
    );
  }

  Future<AuthResponse?> signIn({
    required String email,
    required String password,
  }) async {
    if (_client == null) return null;
    if (!isUmindanaoEmail(email)) {
      throw const AuthException(
        'Please use a valid University of Mindanao email (@umindanao.edu.ph).',
      );
    }
    return await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<bool> signInWithGoogle() async {
    if (_client == null) return false;
    return await _client.auth.signInWithOAuth(OAuthProvider.google);
  }

  Future<void> signOut() async {
    if (_client == null) return;
    await _client.auth.signOut();
  }

  Future<AuthResponse?> verifySignupOtp({
    required String email,
    required String token,
  }) async {
    if (_client == null) return null;
    return await _client.auth.verifyOTP(
      type: OtpType.signup,
      email: email.trim(),
      token: token.trim(),
    );
  }

  Future<void> resendSignupOtp({required String email}) async {
    if (_client == null) return;
    await _client.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
    );
  }

  Future<void> resetPassword({required String email}) async {
    if (_client == null) return;
    if (!isUmindanaoEmail(email)) {
      throw const AuthException(
        'Please use a valid University of Mindanao email (@umindanao.edu.ph).',
      );
    }
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  Future<Person?> fetchProfile(
    String userId, {
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return null;
    try {
      final res = await _client
          .from('profiles')
          .select(SupabaseService.profileSelect)
          .eq('id', userId)
          .maybeSingle();
      if (res == null) return null;
      return Person.fromJson(SupabaseService.hydrateProfileJson(res));
    } catch (_) {
      if (rethrowOnError) rethrow;
      return null;
    }
  }

  Future<List<Person>> fetchPublicProfiles({int limit = 100}) async {
    if (_client == null) return [];
    try {
      final res = await _client
          .from('profiles')
          .select(SupabaseService.profileSelect)
          .limit(limit);
      return (res as List<dynamic>)
          .map((row) => Person.fromJson(SupabaseService.hydrateProfileJson(row as Map<String, dynamic>)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Subscribes to live profile updates (e.g. cosmetics, badges, online status)
  /// so equipped cosmetics become visible to other users immediately.
  /// Returns an unsubscribe callback.
  void Function()? subscribeToProfiles(void Function(Person) onProfileUpdated) {
    final client = _client;
    if (client == null) return null;
    final channel = client.channel('public:profiles_live');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'profiles',
          callback: (payload) {
            final record = payload.newRecord;
            if (record.isEmpty) return;
            try {
              final person = Person.fromJson(SupabaseService.hydrateProfileJson(record));
              onProfileUpdated(person);
            } catch (_) {}
          },
        )
        .subscribe();
    return () => client.removeChannel(channel);
  }

  Future<void> setOnlineStatus(String userId, bool isOnline) async {
    if (_client == null) return;
    try {
      await _client.from('profiles').update({
        'is_online': isOnline,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
    } catch (_) {}
  }

  Future<Person?> awardProgress({
    int xp = 0,
    int campusPoints = 0,
    String? claimedAchievementId,
  }) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('award_user_progress', params: {
        'p_xp': xp,
        'p_campus_points': campusPoints,
        if (claimedAchievementId != null)
          'p_claimed_achievement_id': claimedAchievementId,
      });
      if (res is Map<String, dynamic>) {
        return Person.fromJson(SupabaseService.hydrateProfileJson(res));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Person?> consumeInventoryItem(String itemId) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('consume_inventory_item', params: {
        'p_item_id': itemId,
      });
      if (res is Map<String, dynamic>) {
        return Person.fromJson(SupabaseService.hydrateProfileJson(res));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> updateProfile({
    required String userId,
    String? firstName,
    String? lastName,
    String? displayName,
    String? bio,
    String? schoolName,
    String? academicLevel,
    List<String>? subjects,
    String? avatarUrl,
    bool? setupComplete,
    double? hourlyRate,
    List<String>? availableDays,
    String? availableWindow,
    List<int>? supportedDurations,
    String? equippedCosmetic,
    bool clearEquippedCosmetic = false,
    List<String>? equippedBadges,
  }) async {
    if (_client == null) return;
    final updates = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };
    var resolvedFirst = firstName?.trim();
    var resolvedLast = lastName?.trim();
    if ((resolvedFirst == null || resolvedFirst.isEmpty) &&
        (resolvedLast == null || resolvedLast.isEmpty) &&
        displayName != null &&
        displayName.trim().isNotEmpty) {
      final split = Person.splitFullName(displayName);
      resolvedFirst = split.$1;
      resolvedLast = split.$2;
    }
    if (resolvedFirst != null) updates['first_name'] = resolvedFirst;
    if (resolvedLast != null) updates['last_name'] = resolvedLast;
    if (bio != null) updates['bio'] = bio;
    if (schoolName != null) updates['school_name'] = schoolName;
    if (academicLevel != null) updates['academic_level'] = academicLevel;
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;
    if (setupComplete != null) updates['setup_complete'] = setupComplete;
    if (hourlyRate != null) updates['hourly_rate'] = hourlyRate;
    if (availableWindow != null) updates['available_window'] = availableWindow;
    if (clearEquippedCosmetic) {
      updates['equipped_cosmetic'] = null;
    } else if (equippedCosmetic != null) {
      updates['equipped_cosmetic'] = equippedCosmetic;
    }
    if (equippedBadges != null) {
      updates['equipped_badges'] = equippedBadges;
    }

    await _client.from('profiles').update(updates).eq('id', userId);

    // Sync 3NF junction tables
    if (subjects != null) {
      await _client.from('profile_subjects').delete().eq('profile_id', userId);
      final subjectRows = <Map<String, dynamic>>[];
      for (final name in subjects) {
        final subjId = await SupabaseService.ensureSubjectId(_client, name);
        if (subjId != null) {
          subjectRows.add({'profile_id': userId, 'subject_id': subjId});
        }
      }
      if (subjectRows.isNotEmpty) {
        await _client.from('profile_subjects').insert(subjectRows);
      }
    }

    if (availableDays != null) {
      await _client.from('tutor_availability_days').delete().eq('profile_id', userId);
      if (availableDays.isNotEmpty) {
        await _client.from('tutor_availability_days').insert(
              availableDays
                  .map((d) => {'profile_id': userId, 'day_of_week': d})
                  .toList(),
            );
      }
    }

    if (supportedDurations != null) {
      await _client.from('tutor_supported_durations').delete().eq('profile_id', userId);
      if (supportedDurations.isNotEmpty) {
        await _client.from('tutor_supported_durations').insert(
              supportedDurations
                  .map((m) => {'profile_id': userId, 'duration_minutes': m})
                  .toList(),
            );
      }
    }
  }
}
