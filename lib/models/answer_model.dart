export 'answer_reply_model.dart';

class Answer {
  final String id;
  final String questionId;
  final String authorId;
  final String authorName;
  final String? authorAvatar;
  final bool authorVerified;
  final String body;
  final bool isBest;
  final int likeCount;
  final bool isLiked;
  final DateTime createdAt;

  const Answer({
    required this.id,
    required this.questionId,
    required this.authorId,
    required this.authorName,
    this.authorAvatar,
    this.authorVerified = false,
    required this.body,
    this.isBest = false,
    this.likeCount = 0,
    this.isLiked = false,
    required this.createdAt,
  });

  factory Answer.fromJson(Map<String, dynamic> json) {
    return Answer(
      id: json['id'] as String? ?? '',
      questionId: json['question_id'] as String? ?? json['questionId'] as String? ?? '',
      authorId: json['author_id'] as String? ?? json['authorId'] as String? ?? '',
      authorName: json['author_name'] as String? ?? json['authorName'] as String? ?? 'Campus Peer',
      authorAvatar: json['author_avatar'] as String? ?? json['authorAvatar'] as String?,
      authorVerified: json['author_verified'] as bool? ?? json['authorVerified'] as bool? ?? false,
      body: json['body'] as String? ?? '',
      isBest: json['is_best'] as bool? ?? json['isBest'] as bool? ?? false,
      likeCount: (json['like_count'] as num?)?.toInt() ?? (json['likeCount'] as num?)?.toInt() ?? 0,
      isLiked: json['is_liked'] as bool? ?? json['isLiked'] as bool? ?? false,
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
      'question_id': questionId,
      'author_id': authorId,
      'author_name': authorName,
      'author_avatar': authorAvatar,
      'author_verified': authorVerified,
      'body': body,
      'is_best': isBest,
      'like_count': likeCount,
      'is_liked': isLiked,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Answer copyWith({
    String? id,
    String? questionId,
    String? authorId,
    String? authorName,
    String? authorAvatar,
    bool? authorVerified,
    String? body,
    bool? isBest,
    int? likeCount,
    bool? isLiked,
    DateTime? createdAt,
  }) {
    return Answer(
      id: id ?? this.id,
      questionId: questionId ?? this.questionId,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorAvatar: authorAvatar ?? this.authorAvatar,
      authorVerified: authorVerified ?? this.authorVerified,
      body: body ?? this.body,
      isBest: isBest ?? this.isBest,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
