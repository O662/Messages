import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/conversation.dart';
import '../models/message.dart';

class SmsService {
  static const _channel      = MethodChannel('com.example.messages/sms');
  static const _eventChannel = EventChannel('com.example.messages/sms_changes');

  /// Emits whenever the device SMS/MMS database changes.
  static Stream<void> get changes =>
      _eventChannel.receiveBroadcastStream().map<void>((_) {});

  /// Returns conversations with a single stub message built from the snippet.
  /// Full messages are loaded lazily via [getMessagesForThread].
  static Future<List<Conversation>> getConversations() async {
    final raw = await _channel.invokeMethod<String>('getConversations');
    if (raw == null) return [];

    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();

    return list.map((item) {
      final date = item['date'] as int? ?? 0;
      final isRead = (item['read'] as int? ?? 1) == 1;
      final snippet = item['snippet'] as String? ?? '';

      final stubMessage = Message(
        id: 'stub_${item['thread_id']}',
        body: snippet,
        timestamp: DateTime.fromMillisecondsSinceEpoch(date),
        isFromMe: false,
        type: MessageType.sms,
        status: isRead ? MessageStatus.read : MessageStatus.delivered,
      );

      return Conversation(
        id: item['thread_id'] as String,
        name: item['name'] as String? ?? item['address'] as String? ?? 'Unknown',
        phoneNumber: item['address'] as String? ?? '',
        messages: [stubMessage],
        isFromDevice: true,
      );
    }).toList();
  }

  /// Fetches the full message list for a given thread ID.
  static Future<List<Message>> getMessagesForThread(String threadId) async {
    final raw = await _channel.invokeMethod<String>(
      'getMessages',
      {'threadId': threadId},
    );
    if (raw == null) return [];

    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();

    return list.map((item) {
      final isFromMe = (item['msg_type'] as int) == 2;
      final protocol = item['protocol'] as String? ?? 'sms';
      final hasMedia = item['has_media'] as bool? ?? false;

      MessageStatus status;
      if (!isFromMe) {
        status = (item['read'] as int) == 1
            ? MessageStatus.read
            : MessageStatus.delivered;
      } else {
        final s = item['status'] as int? ?? -1;
        status = s == 64
            ? MessageStatus.read
            : s == 32
                ? MessageStatus.delivered
                : MessageStatus.sent;
      }

      return Message(
        id: item['id'] as String,
        body: item['body'] as String? ?? '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(item['date'] as int),
        isFromMe: isFromMe,
        type: protocol == 'mms' ? MessageType.mms : MessageType.sms,
        mediaType: hasMedia ? 'image' : null,
        status: status,
      );
    }).toList();
  }
}
