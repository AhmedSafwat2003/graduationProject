class Conversation {
  final String conversationId;
  final String? otherPartyName;
  final String? otherPartyImage;
  final String? otherPartyType;
  final String? lastMessage;
  final String? lastMessageTime;
  final int unreadCount;

  Conversation({
    required this.conversationId,
    this.otherPartyName,
    this.otherPartyImage,
    this.otherPartyType,
    this.lastMessage,
    this.lastMessageTime,
    required this.unreadCount,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      conversationId: json['conversationId'],
      otherPartyName: json['otherPartyName'],
      otherPartyImage: json['otherPartyImage'],
      otherPartyType: json['otherPartyType'],
      lastMessage: json['lastMessage'],
      lastMessageTime: json['lastMessageTime'],
      unreadCount: json['unreadCount'] ?? 0,
    );
  }
}

class ChatMessage {
  final String messageId;
  final String senderId;
  final String senderName;
  final String? content;
  final String? mediaUrl;
  final String mediaType;
  final bool isRead;
  final String sentAt;
  final bool isEdited;
  final bool isDeleted;

  ChatMessage({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    this.content,
    this.mediaUrl,
    required this.mediaType,
    required this.isRead,
    required this.sentAt,
    this.isEdited = false,
    this.isDeleted = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      messageId: json['messageId'],
      senderId: json['senderId'],
      senderName: json['senderName'] ?? '',
      content: json['content'],
      mediaUrl: json['mediaUrl'],
      mediaType: json['mediaType'] ?? 'Text',
      isRead: json['isRead'] ?? false,
      sentAt: json['sentAt'] ?? '',
      isEdited: json['isEdited'] ?? false,
      isDeleted: json['isDeleted'] ?? false,
    );
  }
}