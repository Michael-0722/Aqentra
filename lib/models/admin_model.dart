class TutorApplication {
  final String id;
  final String userId;
  final String userName;
  final String? userEmail;
  final List<String> subjects;
  final String experience;
  final String? proofUrl;
  final String status; // pending, approved, rejected
  final DateTime createdAt;

  const TutorApplication({
    required this.id,
    required this.userId,
    required this.userName,
    this.userEmail,
    required this.subjects,
    required this.experience,
    this.proofUrl,
    this.status = 'pending',
    required this.createdAt,
  });

  factory TutorApplication.fromJson(Map<String, dynamic> json) {
    return TutorApplication(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? json['userId'] as String? ?? '',
      userName: json['user_name'] as String? ?? json['userName'] as String? ?? 'Applicant',
      userEmail: json['user_email'] as String? ?? json['userEmail'] as String?,
      subjects: (json['subjects'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
      experience: json['experience'] as String? ?? '',
      proofUrl: json['proof_url'] as String? ?? json['proofUrl'] as String?,
      status: json['status'] as String? ?? 'pending',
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
      'user_id': userId,
      'user_name': userName,
      'user_email': userEmail,
      'subjects': subjects,
      'experience': experience,
      'proof_url': proofUrl,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class ReportItem {
  final String id;
  final String reporterId;
  final String? reporterName;
  final String targetType; // question, answer, reply, user
  final String targetId;
  final String? targetPreview;
  final String reason;
  final String status; // pending, dismissed, removed
  final DateTime createdAt;

  const ReportItem({
    required this.id,
    required this.reporterId,
    this.reporterName,
    required this.targetType,
    required this.targetId,
    this.targetPreview,
    required this.reason,
    this.status = 'pending',
    required this.createdAt,
  });

  factory ReportItem.fromJson(Map<String, dynamic> json) {
    return ReportItem(
      id: json['id'] as String? ?? '',
      reporterId: json['reporter_id'] as String? ?? json['reporterId'] as String? ?? '',
      reporterName: json['reporter_name'] as String? ?? json['reporterName'] as String?,
      targetType: json['target_type'] as String? ?? json['targetType'] as String? ?? 'question',
      targetId: json['target_id'] as String? ?? json['targetId'] as String? ?? '',
      targetPreview: json['target_preview'] as String? ?? json['targetPreview'] as String?,
      reason: json['reason'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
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
      'reporter_id': reporterId,
      'reporter_name': reporterName,
      'target_type': targetType,
      'target_id': targetId,
      'target_preview': targetPreview,
      'reason': reason,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
