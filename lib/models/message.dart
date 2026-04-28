enum MessageType { sms, mms, rcs }

enum MessageStatus { sending, sent, delivered, read, failed }

class Message {
  final String id;
  final String body;
  final DateTime timestamp;
  final bool isFromMe;
  final MessageType type;
  final String? mediaType; // 'image' | 'video' | 'audio'
  final MessageStatus status;
  final List<String> reactions;

  const Message({
    required this.id,
    required this.body,
    required this.timestamp,
    required this.isFromMe,
    required this.type,
    this.mediaType,
    this.status = MessageStatus.sent,
    this.reactions = const [],
  });
}
