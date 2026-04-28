import 'package:flutter/material.dart';
import '../models/conversation.dart';
import '../models/message.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';

class ConversationTile extends StatelessWidget {
  final Conversation conversation;
  final VoidCallback onTap;

  const ConversationTile({
    super.key,
    required this.conversation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final last = conversation.lastMessage;
    final hasUnread = conversation.unreadCount > 0;

    return InkWell(
      onTap: onTap,
      child: Container(
        color: isDark ? const Color(0xFF0D0D14) : const Color(0xFFF4F4F8),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            _Avatar(conversation: conversation),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (conversation.isPinned) ...[
                        Icon(Icons.push_pin_rounded, size: 13,
                            color: theme.colorScheme.primary),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          conversation.name,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: hasUnread
                                ? FontWeight.w700
                                : FontWeight.w500,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        last != null
                            ? TimeUtils.formatConversationTime(last.timestamp)
                            : '',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: hasUnread
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface.withOpacity(0.45),
                          fontWeight: hasUnread
                              ? FontWeight.w600
                              : FontWeight.normal,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      _TypeBadge(type: conversation.messageType),
                      const SizedBox(width: 6),
                      Expanded(child: _MessagePreview(conversation: conversation)),
                      if (hasUnread) ...[
                        const SizedBox(width: 8),
                        _UnreadBadge(count: conversation.unreadCount),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final Conversation conversation;

  const _Avatar({required this.conversation});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.avatarFor(conversation.name);
    final initial = conversation.name.isNotEmpty
        ? conversation.name[0].toUpperCase()
        : '?';

    return Hero(
      tag: 'avatar_${conversation.id}',
      child: CircleAvatar(
        radius: 28,
        backgroundColor: color,
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final MessageType type;

  const _TypeBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (type) {
      MessageType.sms => ('SMS', AppColors.smsBadge),
      MessageType.mms => ('MMS', AppColors.mmsBadge),
      MessageType.rcs => ('RCS', AppColors.rcsBadge),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _MessagePreview extends StatelessWidget {
  final Conversation conversation;

  const _MessagePreview({required this.conversation});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = conversation.lastMessage;
    if (last == null) return const SizedBox.shrink();

    final hasUnread = conversation.unreadCount > 0;
    final dimColor = theme.colorScheme.onSurface.withOpacity(0.45);
    final activeColor = theme.colorScheme.onSurface.withOpacity(0.72);

    Widget preview;
    if (last.mediaType != null) {
      final icon = last.mediaType == 'video'
          ? Icons.videocam_rounded
          : last.mediaType == 'audio'
              ? Icons.mic_rounded
              : Icons.image_rounded;
      final label = last.mediaType == 'video'
          ? 'Video'
          : last.mediaType == 'audio'
              ? 'Voice message'
              : 'Photo';
      preview = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.mmsBadge),
          const SizedBox(width: 3),
          Text(label,
              style: const TextStyle(
                color: AppColors.mmsBadge,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              )),
          if (last.body.isNotEmpty) ...[
            Text(' · ',
                style: TextStyle(color: dimColor, fontSize: 13)),
            Flexible(
              child: Text(
                last.body,
                style: TextStyle(color: dimColor, fontSize: 13),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      );
    } else {
      preview = Text(
        last.isFromMe ? 'You: ${last.body}' : last.body,
        style: TextStyle(
          color: hasUnread ? activeColor : dimColor,
          fontSize: 13,
          fontWeight: hasUnread ? FontWeight.w500 : FontWeight.normal,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    return preview;
  }
}

class _UnreadBadge extends StatelessWidget {
  final int count;

  const _UnreadBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
