enum AchievementCategory { qna, tutoring, streak, campus }

class Achievement {
  final String id;
  final String title;
  final String description;
  final String icon;
  final int rewardXp;
  final int rewardCoins;
  final int currentProgress;
  final int targetProgress;
  final bool isClaimed;
  final AchievementCategory category;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.rewardXp,
    required this.rewardCoins,
    this.currentProgress = 0,
    required this.targetProgress,
    this.isClaimed = false,
    required this.category,
  });

  bool get isCompleted => currentProgress >= targetProgress;
  bool get canClaim => isCompleted && !isClaimed;
  double get progressFraction => (currentProgress / targetProgress).clamp(0.0, 1.0);

  Achievement copyWith({
    String? id,
    String? title,
    String? description,
    String? icon,
    int? rewardXp,
    int? rewardCoins,
    int? currentProgress,
    int? targetProgress,
    bool? isClaimed,
    AchievementCategory? category,
  }) {
    return Achievement(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      rewardXp: rewardXp ?? this.rewardXp,
      rewardCoins: rewardCoins ?? this.rewardCoins,
      currentProgress: currentProgress ?? this.currentProgress,
      targetProgress: targetProgress ?? this.targetProgress,
      isClaimed: isClaimed ?? this.isClaimed,
      category: category ?? this.category,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'icon': icon,
    'rewardXp': rewardXp,
    'rewardCoins': rewardCoins,
    'currentProgress': currentProgress,
    'targetProgress': targetProgress,
    'isClaimed': isClaimed,
    'category': category.name,
  };

  factory Achievement.fromJson(Map<String, dynamic> json) {
    return Achievement(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      icon: json['icon'] as String,
      rewardXp: (json['rewardXp'] as num).toInt(),
      rewardCoins: (json['rewardCoins'] as num).toInt(),
      currentProgress: (json['currentProgress'] as num?)?.toInt() ?? 0,
      targetProgress: (json['targetProgress'] as num).toInt(),
      isClaimed: json['isClaimed'] as bool? ?? false,
      category: AchievementCategory.values.firstWhere(
        (c) => c.name == json['category'],
        orElse: () => AchievementCategory.qna,
      ),
    );
  }
}
