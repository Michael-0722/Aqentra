class AppNotification {
  final String id;
  final String recipientId;
  final String actorId;
  final String actorName;
  final String? actorAvatar;
  final String type; // answer, tutoring, upvote, system
  final Map<String, dynamic> payload;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.recipientId,
    required this.actorId,
    required this.actorName,
    this.actorAvatar,
    required this.type,
    this.payload = const {},
    this.isRead = false,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String? ?? '',
      recipientId: json['recipient_id'] as String? ?? json['recipientId'] as String? ?? '',
      actorId: json['actor_id'] as String? ?? json['actorId'] as String? ?? '',
      actorName: json['actor_name'] as String? ?? json['actorName'] as String? ?? 'Campus Friend',
      actorAvatar: json['actor_avatar'] as String? ?? json['actorAvatar'] as String?,
      type: json['type'] as String? ?? 'system',
      payload: (json['payload'] as Map<String, dynamic>?) ?? const {},
      isRead: json['is_read'] as bool? ?? json['isRead'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : (json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
              : DateTime.now()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'recipient_id': recipientId,
      'actor_id': actorId,
      'actor_name': actorName,
      'actor_avatar': actorAvatar,
      'type': type,
      'payload': payload,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  AppNotification copyWith({
    String? id,
    String? recipientId,
    String? actorId,
    String? actorName,
    String? actorAvatar,
    String? type,
    Map<String, dynamic>? payload,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return AppNotification(
      id: id ?? this.id,
      recipientId: recipientId ?? this.recipientId,
      actorId: actorId ?? this.actorId,
      actorName: actorName ?? this.actorName,
      actorAvatar: actorAvatar ?? this.actorAvatar,
      type: type ?? this.type,
      payload: payload ?? this.payload,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
