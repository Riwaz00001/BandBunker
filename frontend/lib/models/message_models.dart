class ChatMessage {
  final int messageId;
  final int senderId;
  final String senderName;
  final String? senderProfilePicUrl;
  final String content;
  final DateTime createdAt;

  ChatMessage({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    this.senderProfilePicUrl,
    required this.content,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      messageId: json['message_id'] as int? ?? 0,
      senderId: json['sender_id'] as int? ?? 0,
      senderName: json['sender_name'] as String? ?? '',
      senderProfilePicUrl: json['sender_profile_pic_url'] as String?,
      content: json['content'] as String? ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'message_id': messageId,
      'sender_id': senderId,
      'sender_name': senderName,
      'sender_profile_pic_url': senderProfilePicUrl,
      'content': content,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class MessageResponse {
  final int messageId;
  final int bandId;
  final int senderId;
  final String senderName;
  final String? senderProfilePicUrl;
  final String content;
  final DateTime createdAt;

  MessageResponse({
    required this.messageId,
    required this.bandId,
    required this.senderId,
    required this.senderName,
    this.senderProfilePicUrl,
    required this.content,
    required this.createdAt,
  });

  factory MessageResponse.fromJson(Map<String, dynamic> json) {
    return MessageResponse(
      messageId: json['message_id'] as int? ?? 0,
      bandId: json['band_id'] as int? ?? 0,
      senderId: json['sender_id'] as int? ?? 0,
      senderName: json['sender_name'] as String? ?? '',
      senderProfilePicUrl: json['sender_profile_pic_url'] as String?,
      content: json['content'] as String? ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  ChatMessage toChatMessage() {
    return ChatMessage(
      messageId: messageId,
      senderId: senderId,
      senderName: senderName,
      senderProfilePicUrl: senderProfilePicUrl,
      content: content,
      createdAt: createdAt,
    );
  }
}