class ChatMessage {
  final String id;
  final String sessionId;
  final String senderId;
  final String? senderName;
  final String body;
  final String messageType; // text, code, material, system
  final String? attachmentTitle;
  final String? attachmentType; // Notes, PDFs, Slides
  final String? attachmentUrl;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.sessionId,
    required this.senderId,
    this.senderName,
    required this.body,
    this.messageType = 'text',
    this.attachmentTitle,
    this.attachmentType,
    this.attachmentUrl,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String? ?? '',
      sessionId: json['session_id'] as String? ?? json['sessionId'] as String? ?? '',
      senderId: json['sender_id'] as String? ?? json['senderId'] as String? ?? '',
      senderName: json['sender_name'] as String? ?? json['senderName'] as String?,
      body: json['body'] as String? ?? json['text'] as String? ?? '',
      messageType: json['message_type'] as String? ??
          json['messageType'] as String? ??
          (json['is_code_snippet'] == true ? 'code' : 'text'),
      attachmentTitle: json['attachment_title'] as String? ?? json['attachmentTitle'] as String?,
      attachmentType: json['attachment_type'] as String? ?? json['attachmentType'] as String?,
      attachmentUrl: json['attachment_url'] as String? ?? json['attachmentUrl'] as String?,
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
      'session_id': sessionId,
      'sender_id': senderId,
      'sender_name': senderName,
      'body': body,
      'message_type': messageType,
      if (attachmentTitle != null) 'attachment_title': attachmentTitle,
      if (attachmentType != null) 'attachment_type': attachmentType,
      if (attachmentUrl != null) 'attachment_url': attachmentUrl,
      'created_at': createdAt.toIso8601String(),
    };
  }

  ChatMessage copyWith({
    String? id,
    String? sessionId,
    String? senderId,
    String? senderName,
    String? body,
    String? messageType,
    String? attachmentTitle,
    String? attachmentType,
    String? attachmentUrl,
    DateTime? createdAt,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      body: body ?? this.body,
      messageType: messageType ?? this.messageType,
      attachmentTitle: attachmentTitle ?? this.attachmentTitle,
      attachmentType: attachmentType ?? this.attachmentType,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
