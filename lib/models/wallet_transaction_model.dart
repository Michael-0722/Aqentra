class WalletTransaction {
  final String id;
  final String userId;
  final String? sessionId;
  final String type; // topup, escrow_hold, tutor_payout, platform_fee, refund, withdrawal
  final double amount;
  final String description;
  final String? payoutQrUrl;
  final String status; // completed, pending, rejected
  final DateTime createdAt;

  const WalletTransaction({
    required this.id,
    required this.userId,
    this.sessionId,
    required this.type,
    required this.amount,
    required this.description,
    this.payoutQrUrl,
    this.status = 'completed',
    required this.createdAt,
  });

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? json['userId'] as String? ?? 'platform',
      sessionId: json['session_id'] as String? ?? json['sessionId'] as String?,
      type: json['type'] as String? ?? 'topup',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      description: json['description'] as String? ?? '',
      payoutQrUrl: json['payout_qr_url'] as String? ?? json['payoutQrUrl'] as String?,
      status: json['status'] as String? ?? 'completed',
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
      'session_id': sessionId,
      'type': type,
      'amount': amount,
      'description': description,
      if (payoutQrUrl != null) 'payout_qr_url': payoutQrUrl,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  WalletTransaction copyWith({
    String? id,
    String? userId,
    String? sessionId,
    String? type,
    double? amount,
    String? description,
    String? payoutQrUrl,
    String? status,
    DateTime? createdAt,
  }) {
    return WalletTransaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      sessionId: sessionId ?? this.sessionId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      payoutQrUrl: payoutQrUrl ?? this.payoutQrUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
