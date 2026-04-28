import 'message.dart';

class Conversation {
  final String id;
  final String name;
  final String phoneNumber;
  final List<Message> messages;
  final bool isPinned;
  final bool isFromDevice;
  final bool isImportant;

  const Conversation({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.messages,
    this.isPinned = false,
    this.isFromDevice = false,
    this.isImportant = false,
  });

  Message? get lastMessage => messages.isNotEmpty ? messages.last : null;

  int get unreadCount =>
      messages.where((m) => !m.isFromMe && m.status != MessageStatus.read).length;

  MessageType get messageType => lastMessage?.type ?? MessageType.sms;

  bool get isPromotion {
    final promoKeywords = RegExp(
      r'\b(sale|deal|offer|discount|promo|% off|free|coupon|shop now|limited time|expires?|click here|reply stop|unsubscribe|savings?|exclusive)\b',
      caseSensitive: false,
    );
    return messages.any((m) => !m.isFromMe && promoKeywords.hasMatch(m.body));
  }

  bool get is2Factor {
    final otpKeywords = RegExp(
      r'\b(code|otp|one.time passcode|passcode|verification code|verify|authenticate|2fa|security code|access code)\b',
      caseSensitive: false,
    );
    return messages.any((m) => !m.isFromMe && otpKeywords.hasMatch(m.body));
  }
}
