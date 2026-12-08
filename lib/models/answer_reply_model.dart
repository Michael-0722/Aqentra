class AnswerReply {
  final String id;
  final String answerId;
  final String questionId;
  final String? parentReplyId;
  final String? replyingToName;
  final String authorId;
  final String authorName;
  final String? authorAvatar;
  final bool authorVerified;
  final String body;
  final int likeCount;
  final bool isLiked;
  final DateTime createdAt;

  const AnswerReply({
    required this.id,
    required this.answerId,
    required this.questionId,
    this.parentReplyId,
    this.replyingToName,
    required this.authorId,
    required this.authorName,
    this.authorAvatar,
    this.authorVerified = false,
    required this.body,
    this.likeCount = 0,
    this.isLiked = false,
    required this.createdAt,
  });

  factory AnswerReply.fromJson(Map<String, dynamic> json) {
    return AnswerReply(
      id: json['id'] as String? ?? '',
      answerId: json['answer_id'] as String? ?? json['answerId'] as String? ?? '',
      questionId: json['question_id'] as String? ?? json['questionId'] as String? ?? '',
      parentReplyId: json['parent_reply_id'] as String? ?? json['parentReplyId'] as String?,
      replyingToName: json['replying_to_name'] as String? ?? json['replyingToName'] as String?,
      authorId: json['author_id'] as String? ?? json['authorId'] as String? ?? '',
      authorName: json['author_name'] as String? ?? json['authorName'] as String? ?? 'Campus Peer',
      authorAvatar: json['author_avatar'] as String? ?? json['authorAvatar'] as String?,
      authorVerified: json['author_verified'] as bool? ?? json['authorVerified'] as bool? ?? false,
      body: json['body'] as String? ?? '',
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
      'answer_id': answerId,
      'question_id': questionId,
      'parent_reply_id': parentReplyId,
      'replying_to_name': replyingToName,
      'author_id': authorId,
      'author_name': authorName,
      'author_avatar': authorAvatar,
      'author_verified': authorVerified,
      'body': body,
      'like_count': likeCount,
      'is_liked': isLiked,
      'created_at': createdAt.toIso8601String(),
    };
  }

  AnswerReply copyWith({
    String? id,
    String? answerId,
    String? questionId,
    String? parentReplyId,
    String? replyingToName,
    String? authorId,
    String? authorName,
    String? authorAvatar,
    bool? authorVerified,
    String? body,
    int? likeCount,
    bool? isLiked,
    DateTime? createdAt,
  }) {
    return AnswerReply(
      id: id ?? this.id,
      answerId: answerId ?? this.answerId,
      questionId: questionId ?? this.questionId,
      parentReplyId: parentReplyId ?? this.parentReplyId,
      replyingToName: replyingToName ?? this.replyingToName,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorAvatar: authorAvatar ?? this.authorAvatar,
      authorVerified: authorVerified ?? this.authorVerified,
      body: body ?? this.body,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
