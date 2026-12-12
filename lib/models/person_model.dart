class Person {
  final String id;
  final String firstName;
  final String lastName;
  final String _displayName;
  final String? email;
  final String? avatarUrl;
  final String? academicLevel;
  final List<String> subjects;
  final String? schoolName;
  final String? bio;
  final bool isTutor;
  final bool isVerified;
  final bool isAdmin;
  final bool isModerator;
  final bool isTutorPending;
  final bool isOnline;
  final int xp;
  final int streak;
  final double rating;
  final int sessionCount;
  final bool setupComplete;
  final double hourlyRate;
  final double walletBalance;
  final double withdrawableBalance;
  final double pendingEscrow;
  final int campusPoints;
  final String? equippedCosmetic;
  final List<String> equippedBadges;
  final List<String> inventory;
  final List<String> claimedAchievements;
  final List<String> availableDays;
  final String availableWindow;
  final List<int> supportedDurations;
  final DateTime? createdAt;

  const Person({
    required this.id,
    this.firstName = '',
    this.lastName = '',
    String displayName = '',
    this.email,
    this.avatarUrl,
    this.academicLevel,
    this.subjects = const [],
    this.schoolName,
    this.bio,
    this.isTutor = false,
    this.isVerified = false,
    this.isAdmin = false,
    this.isModerator = false,
    this.isTutorPending = false,
    this.isOnline = false,
    this.xp = 0,
    this.streak = 0,
    this.rating = 5.0,
    this.sessionCount = 0,
    this.setupComplete = false,
    this.hourlyRate = 0.0,
    this.walletBalance = 0.0,
    this.withdrawableBalance = 0.0,
    this.pendingEscrow = 0.0,
    this.campusPoints = 0,
    this.equippedCosmetic,
    this.equippedBadges = const [],
    this.inventory = const [],
    this.claimedAchievements = const [],
    this.availableDays = const ['Mon', 'Wed', 'Fri'],
    this.availableWindow = '2:00 PM - 6:00 PM',
    this.supportedDurations = const [30, 45, 60],
    this.createdAt,
  }) : _displayName = displayName; // ignore: prefer_initializing_formals

  /// Splits a combined full name string into `(firstName, lastName)`.
  static (String, String) splitFullName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return ('', '');
    if (parts.length == 1) return (parts.first, '');
    return (parts.sublist(0, parts.length - 1).join(' '), parts.last);
  }

  String get displayName {
    final combined = [firstName.trim(), lastName.trim()]
        .where((s) => s.isNotEmpty)
        .join(' ');
    if (combined.isNotEmpty) return combined;
    return _displayName.isNotEmpty ? _displayName : 'Anonymous';
  }

  String get resolvedFirstName =>
      firstName.trim().isNotEmpty ? firstName.trim() : splitFullName(_displayName).$1;

  String get resolvedLastName =>
      lastName.trim().isNotEmpty ? lastName.trim() : splitFullName(_displayName).$2;

  int get streakDays => streak;
  String get role => isAdmin ? 'admin' : (isModerator ? 'moderator' : 'user');
  bool get canModerate => isAdmin || isModerator;
  bool get isFreeVolunteer => hourlyRate <= 0.0;

  factory Person.fromJson(Map<String, dynamic> json) {
    final rawBadges = json['equipped_badges'] as List<dynamic>? ??
        json['equippedBadges'] as List<dynamic>?;
    final rawInventory = json['inventory'] as List<dynamic>?;
    final rawClaimed = json['claimed_achievements'] as List<dynamic>? ??
        json['claimedAchievements'] as List<dynamic>?;
    final rawDays = json['available_days'] as List<dynamic>? ??
        json['availableDays'] as List<dynamic>?;
    final rawDurations = json['supported_durations'] as List<dynamic>? ??
        json['supportedDurations'] as List<dynamic>?;

    final rawDisplay =
        json['display_name'] as String? ?? json['displayName'] as String? ?? '';
    var first =
        (json['first_name'] as String? ?? json['firstName'] as String? ?? '').trim();
    var last =
        (json['last_name'] as String? ?? json['lastName'] as String? ?? '').trim();
    if (first.isEmpty && last.isEmpty && rawDisplay.trim().isNotEmpty) {
      final split = splitFullName(rawDisplay);
      first = split.$1;
      last = split.$2;
    }

    return Person(
      id: json['id'] as String? ?? '',
      firstName: first,
      lastName: last,
      displayName: rawDisplay.isNotEmpty ? rawDisplay : 'Anonymous',
      email: json['email'] as String?,
      avatarUrl: json['avatar_url'] as String? ?? json['avatarUrl'] as String?,
      academicLevel: json['academic_level'] as String? ?? json['academicLevel'] as String?,
      subjects: (json['subjects'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
      schoolName: json['school_name'] as String? ?? json['schoolName'] as String?,
      bio: json['bio'] as String?,
      isTutor: json['is_tutor'] as bool? ?? json['isTutor'] as bool? ?? false,
      isVerified: json['is_verified'] as bool? ?? json['isVerified'] as bool? ?? false,
      isAdmin: json['is_admin'] as bool? ?? json['isAdmin'] as bool? ?? false,
      isModerator: json['is_moderator'] as bool? ?? json['isModerator'] as bool? ?? false,
      isTutorPending: json['is_tutor_pending'] as bool? ?? json['isTutorPending'] as bool? ?? false,
      isOnline: json['is_online'] as bool? ?? json['isOnline'] as bool? ?? false,
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      sessionCount: (json['session_count'] as num?)?.toInt() ?? (json['sessionCount'] as num?)?.toInt() ?? 0,
      setupComplete: json['setup_complete'] as bool? ?? json['setupComplete'] as bool? ?? false,
      hourlyRate: (json['hourly_rate'] as num?)?.toDouble() ??
          (json['hourlyRate'] as num?)?.toDouble() ??
          0.0,
      walletBalance: (json['wallet_balance'] as num?)?.toDouble() ??
          (json['walletBalance'] as num?)?.toDouble() ??
          0.0,
      withdrawableBalance: (json['withdrawable_balance'] as num?)?.toDouble() ??
          (json['withdrawableBalance'] as num?)?.toDouble() ??
          0.0,
      pendingEscrow: (json['pending_escrow'] as num?)?.toDouble() ??
          (json['pendingEscrow'] as num?)?.toDouble() ??
          0.0,
      campusPoints: (json['campus_points'] as num?)?.toInt() ??
          (json['campusPoints'] as num?)?.toInt() ??
          0,
      equippedCosmetic: json['equipped_cosmetic'] as String? ??
          json['equippedCosmetic'] as String?,
      equippedBadges: rawBadges != null
          ? rawBadges.map((e) => e.toString()).toList()
          : const [],
      inventory: rawInventory != null
          ? rawInventory.map((e) => e.toString()).toList()
          : const [],
      claimedAchievements: rawClaimed != null
          ? rawClaimed.map((e) => e.toString()).toList()
          : const [],
      availableDays: rawDays != null
          ? rawDays.map((e) => e.toString()).toList()
          : const ['Mon', 'Wed', 'Fri'],
      availableWindow: json['available_window'] as String? ??
          json['availableWindow'] as String? ??
          '2:00 PM - 6:00 PM',
      supportedDurations: rawDurations != null
          ? rawDurations
              .map((e) => e is num ? e.toInt() : int.tryParse(e.toString()))
              .whereType<int>()
              .toList()
          : const [30, 45, 60],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'first_name': resolvedFirstName,
      'last_name': resolvedLastName,
      'display_name': displayName,
      'email': email,
      'avatar_url': avatarUrl,
      'academic_level': academicLevel,
      'subjects': subjects,
      'school_name': schoolName,
      'bio': bio,
      'is_tutor': isTutor,
      'is_verified': isVerified,
      'is_admin': isAdmin,
      'is_moderator': isModerator,
      'is_tutor_pending': isTutorPending,
      'is_online': isOnline,
      'xp': xp,
      'streak': streak,
      'rating': rating,
      'session_count': sessionCount,
      'setup_complete': setupComplete,
      'hourly_rate': hourlyRate,
      'wallet_balance': walletBalance,
      'withdrawable_balance': withdrawableBalance,
      'pending_escrow': pendingEscrow,
      'campus_points': campusPoints,
      'equipped_cosmetic': equippedCosmetic,
      'equipped_badges': equippedBadges,
      'inventory': inventory,
      'claimed_achievements': claimedAchievements,
      'available_days': availableDays,
      'available_window': availableWindow,
      'supported_durations': supportedDurations,
      'created_at': createdAt?.toIso8601String(),
    };
  }

  Person copyWith({
    String? id,
    String? firstName,
    String? lastName,
    String? displayName,
    String? email,
    String? avatarUrl,
    String? academicLevel,
    List<String>? subjects,
    String? schoolName,
    String? bio,
    bool? isTutor,
    bool? isVerified,
    bool? isAdmin,
    bool? isModerator,
    bool? isTutorPending,
    bool? isOnline,
    int? xp,
    int? streak,
    double? rating,
    int? sessionCount,
    bool? setupComplete,
    double? hourlyRate,
    double? walletBalance,
    double? withdrawableBalance,
    double? pendingEscrow,
    int? campusPoints,
    String? equippedCosmetic,
    bool clearEquippedCosmetic = false,
    List<String>? equippedBadges,
    List<String>? inventory,
    List<String>? claimedAchievements,
    List<String>? availableDays,
    String? availableWindow,
    List<int>? supportedDurations,
    DateTime? createdAt,
  }) {
    final nextFirst = firstName ?? this.firstName;
    final nextLast = lastName ?? this.lastName;
    final nextCombined = [nextFirst.trim(), nextLast.trim()]
        .where((s) => s.isNotEmpty)
        .join(' ');
    final nextDisplay = displayName ??
        ((firstName != null || lastName != null) && nextCombined.isNotEmpty
            ? nextCombined
            : _displayName);

    return Person(
      id: id ?? this.id,
      firstName: nextFirst,
      lastName: nextLast,
      displayName: nextDisplay,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      academicLevel: academicLevel ?? this.academicLevel,
      subjects: subjects ?? this.subjects,
      schoolName: schoolName ?? this.schoolName,
      bio: bio ?? this.bio,
      isTutor: isTutor ?? this.isTutor,
      isVerified: isVerified ?? this.isVerified,
      isAdmin: isAdmin ?? this.isAdmin,
      isModerator: isModerator ?? this.isModerator,
      isTutorPending: isTutorPending ?? this.isTutorPending,
      isOnline: isOnline ?? this.isOnline,
      xp: xp ?? this.xp,
      streak: streak ?? this.streak,
      rating: rating ?? this.rating,
      sessionCount: sessionCount ?? this.sessionCount,
      setupComplete: setupComplete ?? this.setupComplete,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      walletBalance: walletBalance ?? this.walletBalance,
      withdrawableBalance: withdrawableBalance ?? this.withdrawableBalance,
      pendingEscrow: pendingEscrow ?? this.pendingEscrow,
      campusPoints: campusPoints ?? this.campusPoints,
      equippedCosmetic:
          clearEquippedCosmetic ? null : (equippedCosmetic ?? this.equippedCosmetic),
      equippedBadges: equippedBadges ?? this.equippedBadges,
      inventory: inventory ?? this.inventory,
      claimedAchievements: claimedAchievements ?? this.claimedAchievements,
      availableDays: availableDays ?? this.availableDays,
      availableWindow: availableWindow ?? this.availableWindow,
      supportedDurations: supportedDurations ?? this.supportedDurations,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
