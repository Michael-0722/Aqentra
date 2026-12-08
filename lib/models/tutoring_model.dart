class TutoringSession {
  final String id;
  final String tutorId;
  final String? tutorName;
  final String? tutorAvatar;
  final String studentId;
  final String? studentName;
  final String? studentAvatar;
  final String subject;
  final String description;
  final DateTime scheduledAt;
  final String status; // pending, accepted, declined, completed, cancelled
  final int durationMinutes;
  final double hourlyRate;
  final double feePercent;
  final double totalAmount;
  final double platformFee;
  final double tutorPayout;
  final String paymentStatus; // free, held_in_escrow, released, refunded
  final double? studentRating; // 1.0..5.0 in 0.5 increments after completion
  final String? reviewComment;
  final DateTime? ratedAt;

  const TutoringSession({
    required this.id,
    required this.tutorId,
    this.tutorName,
    this.tutorAvatar,
    required this.studentId,
    this.studentName,
    this.studentAvatar,
    required this.subject,
    required this.description,
    required this.scheduledAt,
    this.status = 'pending',
    this.durationMinutes = 45,
    this.hourlyRate = 0.0,
    this.feePercent = 15.0,
    this.totalAmount = 0.0,
    this.platformFee = 0.0,
    this.tutorPayout = 0.0,
    this.paymentStatus = 'free',
    this.studentRating,
    this.reviewComment,
    this.ratedAt,
  });

  bool get isPaid => totalAmount > 0.0;
  bool get isRated => studentRating != null;

  factory TutoringSession.fromJson(Map<String, dynamic> json) {
    final rawRatedAt = json['rated_at'] ?? json['ratedAt'];
    final durationMinutes = (json['duration_minutes'] as num?)?.toInt() ??
        (json['durationMinutes'] as num?)?.toInt() ??
        45;
    final hourlyRate = (json['hourly_rate'] as num?)?.toDouble() ??
        (json['hourlyRate'] as num?)?.toDouble() ??
        0.0;
    final feePercent = (json['fee_percent'] as num?)?.toDouble() ??
        (json['feePercent'] as num?)?.toDouble() ??
        15.0;

    final derivedTotal = ((hourlyRate * (durationMinutes / 60.0)) * 100).roundToDouble() / 100;
    final totalAmount = (json['total_amount'] as num?)?.toDouble() ??
        (json['totalAmount'] as num?)?.toDouble() ??
        derivedTotal;
    final derivedFee = ((totalAmount * (feePercent / 100.0)) * 100).roundToDouble() / 100;
    final platformFee = (json['platform_fee'] as num?)?.toDouble() ??
        (json['platformFee'] as num?)?.toDouble() ??
        derivedFee;
    final tutorPayout = (json['tutor_payout'] as num?)?.toDouble() ??
        (json['tutorPayout'] as num?)?.toDouble() ??
        (((totalAmount - platformFee) * 100).roundToDouble() / 100);

    return TutoringSession(
      id: json['id'] as String? ?? '',
      tutorId: json['tutor_id'] as String? ?? json['tutorId'] as String? ?? '',
      tutorName: json['tutor_name'] as String? ?? json['tutorName'] as String?,
      tutorAvatar: json['tutor_avatar'] as String? ?? json['tutorAvatar'] as String?,
      studentId: json['student_id'] as String? ?? json['studentId'] as String? ?? '',
      studentName: json['student_name'] as String? ?? json['studentName'] as String?,
      studentAvatar: json['student_avatar'] as String? ?? json['studentAvatar'] as String?,
      subject: json['subject'] as String? ?? json['subject_name'] as String? ?? 'General',
      description: json['description'] as String? ?? '',
      scheduledAt: json['scheduled_at'] != null
          ? DateTime.tryParse(json['scheduled_at'].toString()) ?? DateTime.now()
          : (json['scheduledAt'] != null
              ? DateTime.tryParse(json['scheduledAt'].toString()) ?? DateTime.now()
              : DateTime.now()),
      status: json['status'] as String? ?? 'pending',
      durationMinutes: durationMinutes,
      hourlyRate: hourlyRate,
      feePercent: feePercent,
      totalAmount: totalAmount,
      platformFee: platformFee,
      tutorPayout: tutorPayout,
      paymentStatus: json['payment_status'] as String? ??
          json['paymentStatus'] as String? ??
          'free',
      studentRating: (json['student_rating'] as num?)?.toDouble() ??
          (json['studentRating'] as num?)?.toDouble(),
      reviewComment: json['review_comment'] as String? ??
          json['reviewComment'] as String?,
      ratedAt: rawRatedAt != null
          ? DateTime.tryParse(rawRatedAt.toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tutor_id': tutorId,
      'tutor_name': tutorName,
      'tutor_avatar': tutorAvatar,
      'student_id': studentId,
      'student_name': studentName,
      'student_avatar': studentAvatar,
      'subject': subject,
      'description': description,
      'scheduled_at': scheduledAt.toIso8601String(),
      'status': status,
      'duration_minutes': durationMinutes,
      'hourly_rate': hourlyRate,
      'fee_percent': feePercent,
      'total_amount': totalAmount,
      'platform_fee': platformFee,
      'tutor_payout': tutorPayout,
      'payment_status': paymentStatus,
      'student_rating': studentRating,
      'review_comment': reviewComment,
      'rated_at': ratedAt?.toIso8601String(),
    };
  }

  TutoringSession copyWith({
    String? id,
    String? tutorId,
    String? tutorName,
    String? tutorAvatar,
    String? studentId,
    String? studentName,
    String? studentAvatar,
    String? subject,
    String? description,
    DateTime? scheduledAt,
    String? status,
    int? durationMinutes,
    double? hourlyRate,
    double? feePercent,
    double? totalAmount,
    double? platformFee,
    double? tutorPayout,
    String? paymentStatus,
    double? studentRating,
    String? reviewComment,
    DateTime? ratedAt,
  }) {
    return TutoringSession(
      id: id ?? this.id,
      tutorId: tutorId ?? this.tutorId,
      tutorName: tutorName ?? this.tutorName,
      tutorAvatar: tutorAvatar ?? this.tutorAvatar,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      studentAvatar: studentAvatar ?? this.studentAvatar,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      status: status ?? this.status,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      feePercent: feePercent ?? this.feePercent,
      totalAmount: totalAmount ?? this.totalAmount,
      platformFee: platformFee ?? this.platformFee,
      tutorPayout: tutorPayout ?? this.tutorPayout,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      studentRating: studentRating ?? this.studentRating,
      reviewComment: reviewComment ?? this.reviewComment,
      ratedAt: ratedAt ?? this.ratedAt,
    );
  }
}
