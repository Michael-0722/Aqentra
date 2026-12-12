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
  final String status; // sent, delivered, seen
  final DateTime? seenAt;
  final String? replyToMessageId;
  final String? replyToSenderName;
  final String? replyToBody;
  final bool isEdited;
  final DateTime? editedAt;
  final bool isHelpful;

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
    this.status = 'delivered',
    this.seenAt,
    this.replyToMessageId,
    this.replyToSenderName,
    this.replyToBody,
    this.isEdited = false,
    this.editedAt,
    this.isHelpful = false,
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
      status: json['status'] as String? ?? 'delivered',
      seenAt: json['seen_at'] != null
          ? DateTime.tryParse(json['seen_at'].toString())
          : (json['seenAt'] != null
              ? DateTime.tryParse(json['seenAt'].toString())
              : null),
      replyToMessageId:
          json['reply_to_message_id'] as String? ?? json['replyToMessageId'] as String?,
      replyToSenderName:
          json['reply_to_sender_name'] as String? ?? json['replyToSenderName'] as String?,
      replyToBody: json['reply_to_body'] as String? ?? json['replyToBody'] as String?,
      isEdited: json['is_edited'] as bool? ?? json['isEdited'] as bool? ?? false,
      editedAt: json['edited_at'] != null
          ? DateTime.tryParse(json['edited_at'].toString())
          : (json['editedAt'] != null
              ? DateTime.tryParse(json['editedAt'].toString())
              : null),
      isHelpful: json['is_helpful'] as bool? ?? json['isHelpful'] as bool? ?? false,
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
      'status': status,
      if (seenAt != null) 'seen_at': seenAt!.toIso8601String(),
      if (replyToMessageId != null) 'reply_to_message_id': replyToMessageId,
      if (replyToSenderName != null) 'reply_to_sender_name': replyToSenderName,
      if (replyToBody != null) 'reply_to_body': replyToBody,
      'is_edited': isEdited,
      if (editedAt != null) 'edited_at': editedAt!.toIso8601String(),
      'is_helpful': isHelpful,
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
    String? status,
    DateTime? seenAt,
    String? replyToMessageId,
    String? replyToSenderName,
    String? replyToBody,
    bool? isEdited,
    DateTime? editedAt,
    bool? isHelpful,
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
      status: status ?? this.status,
      seenAt: seenAt ?? this.seenAt,
      replyToMessageId: replyToMessageId ?? this.replyToMessageId,
      replyToSenderName: replyToSenderName ?? this.replyToSenderName,
      replyToBody: replyToBody ?? this.replyToBody,
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
      isHelpful: isHelpful ?? this.isHelpful,
    );
  }
}
