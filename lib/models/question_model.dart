class Question {
  final String id;
  final String authorId;
  final String authorName;
  final String? authorAvatar;
  final bool authorVerified;
  final String subject;
  final String? academicLevel;
  final String title;
  final String body;
  final List<String> imageUrls;
  final bool isAnonymous;
  final bool isFlagged;
  final int flagCount;
  final bool isPinned;
  final int viewCount;
  final int likeCount;
  final int answerCount;
  final bool isLiked;
  final DateTime createdAt;

  const Question({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorAvatar,
    this.authorVerified = false,
    required this.subject,
    this.academicLevel,
    required this.title,
    required this.body,
    this.imageUrls = const [],
    this.isAnonymous = false,
    this.isFlagged = false,
    this.flagCount = 0,
    this.isPinned = false,
    this.viewCount = 0,
    this.likeCount = 0,
    this.answerCount = 0,
    this.isLiked = false,
    required this.createdAt,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as String? ?? '',
      authorId: json['author_id'] as String? ?? json['authorId'] as String? ?? '',
      authorName: json['author_name'] as String? ?? json['authorName'] as String? ?? 'Campus Peer',
      authorAvatar: json['author_avatar'] as String? ?? json['authorAvatar'] as String?,
      authorVerified: json['author_verified'] as bool? ?? json['authorVerified'] as bool? ?? false,
      subject: json['subject'] as String? ?? 'General',
      academicLevel: json['academic_level'] as String? ?? json['academicLevel'] as String?,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      imageUrls: (json['image_urls'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          (json['imageUrls'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          const [],
      isAnonymous: json['is_anonymous'] as bool? ?? json['isAnonymous'] as bool? ?? false,
      isFlagged: json['is_flagged'] as bool? ?? json['isFlagged'] as bool? ?? false,
      flagCount: (json['flag_count'] as num?)?.toInt() ?? (json['flagCount'] as num?)?.toInt() ?? 0,
      isPinned: json['is_pinned'] as bool? ?? json['isPinned'] as bool? ?? false,
      viewCount: (json['view_count'] as num?)?.toInt() ?? (json['viewCount'] as num?)?.toInt() ?? 0,
      likeCount: (json['like_count'] as num?)?.toInt() ?? (json['likeCount'] as num?)?.toInt() ?? 0,
      answerCount: (json['answer_count'] as num?)?.toInt() ?? (json['answerCount'] as num?)?.toInt() ?? 0,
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
      'author_id': authorId,
      'author_name': authorName,
      'author_avatar': authorAvatar,
      'author_verified': authorVerified,
      'subject': subject,
      'academic_level': academicLevel,
      'title': title,
      'body': body,
      'image_urls': imageUrls,
      'is_anonymous': isAnonymous,
      'is_flagged': isFlagged,
      'flag_count': flagCount,
      'is_pinned': isPinned,
      'view_count': viewCount,
      'like_count': likeCount,
      'answer_count': answerCount,
      'is_liked': isLiked,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Question copyWith({
    String? id,
    String? authorId,
    String? authorName,
    String? authorAvatar,
    bool? authorVerified,
    String? subject,
    String? academicLevel,
    String? title,
    String? body,
    List<String>? imageUrls,
    bool? isAnonymous,
    bool? isFlagged,
    int? flagCount,
    bool? isPinned,
    int? viewCount,
    int? likeCount,
    int? answerCount,
    bool? isLiked,
    DateTime? createdAt,
  }) {
    return Question(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorAvatar: authorAvatar ?? this.authorAvatar,
      authorVerified: authorVerified ?? this.authorVerified,
      subject: subject ?? this.subject,
      academicLevel: academicLevel ?? this.academicLevel,
      title: title ?? this.title,
      body: body ?? this.body,
      imageUrls: imageUrls ?? this.imageUrls,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      isFlagged: isFlagged ?? this.isFlagged,
      flagCount: flagCount ?? this.flagCount,
      isPinned: isPinned ?? this.isPinned,
      viewCount: viewCount ?? this.viewCount,
      likeCount: likeCount ?? this.likeCount,
      answerCount: answerCount ?? this.answerCount,
      isLiked: isLiked ?? this.isLiked,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
