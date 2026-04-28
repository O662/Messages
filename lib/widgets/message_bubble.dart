import 'package:flutter/material.dart';
import '../models/message.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final bool showTail;

  const MessageBubble({
    super.key,
    required this.message,
    this.showTail = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isMe = message.isFromMe;

    return Padding(
      padding: EdgeInsets.only(
        left: isMe ? 56 : 16,
        right: isMe ? 16 : 56,
        bottom: message.reactions.isNotEmpty ? 22 : 4,
      ),
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              _BubbleBody(
                message: message,
                isDark: isDark,
                theme: theme,
                showTail: showTail,
              ),
              if (message.reactions.isNotEmpty)
                Positioned(
                  bottom: -18,
                  right: isMe ? 8 : null,
                  left: isMe ? null : 8,
                  child: _ReactionRow(reactions: message.reactions),
                ),
            ],
          ),
          if (message.type == MessageType.rcs && isMe) ...[
            const SizedBox(height: 3),
            _ReadReceipt(status: message.status),
          ],
        ],
      ),
    );
  }
}

class _BubbleBody extends StatelessWidget {
  final Message message;
  final bool isDark;
  final ThemeData theme;
  final bool showTail;

  const _BubbleBody({
    required this.message,
    required this.isDark,
    required this.theme,
    required this.showTail,
  });

  @override
  Widget build(BuildContext context) {
    final isMe = message.isFromMe;

    final sentBg = theme.colorScheme.primary;
    final receivedBg = isDark ? const Color(0xFF1F2030) : const Color(0xFFEEEEF5);

    final bubbleColor = isMe ? sentBg : receivedBg;
    final textColor = isMe ? Colors.white : theme.colorScheme.onSurface;
    final timeColor = isMe
        ? Colors.white.withOpacity(0.65)
        : theme.colorScheme.onSurface.withOpacity(0.45);

    final radius = BorderRadius.only(
      topLeft: const Radius.circular(20),
      topRight: const Radius.circular(20),
      bottomLeft: Radius.circular(isMe ? 20 : (showTail ? 4 : 20)),
      bottomRight: Radius.circular(isMe ? (showTail ? 4 : 20) : 20),
    );

    return Container(
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.25 : 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.mediaType != null) _MediaPlaceholder(message: message),
            Padding(
              padding: EdgeInsets.fromLTRB(
                14,
                message.mediaType != null ? 8 : 10,
                14,
                8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.body.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Text(
                            message.body,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 15,
                              height: 1.35,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          TimeUtils.formatBubbleTime(message.timestamp),
                          style: TextStyle(
                            color: timeColor,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  _TypeTag(type: message.type, isMe: isMe),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaPlaceholder extends StatelessWidget {
  final Message message;

  const _MediaPlaceholder({required this.message});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isVideo = message.mediaType == 'video';
    final isAudio = message.mediaType == 'audio';

    return Container(
      height: 160,
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 260),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF2A2A40), const Color(0xFF1A1A2E)]
              : [const Color(0xFFCCCCDD), const Color(0xFFBBBBCC)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isVideo
                ? Icons.play_circle_outline_rounded
                : isAudio
                    ? Icons.mic_none_rounded
                    : Icons.image_outlined,
            size: 40,
            color: Colors.white.withOpacity(0.7),
          ),
          const SizedBox(height: 6),
          Text(
            isVideo ? 'Video' : isAudio ? 'Voice Message' : 'Photo',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeTag extends StatelessWidget {
  final MessageType type;
  final bool isMe;

  const _TypeTag({required this.type, required this.isMe});

  @override
  Widget build(BuildContext context) {
    if (type == MessageType.sms) return const SizedBox.shrink();

    final (label, color) = switch (type) {
      MessageType.mms => ('MMS', AppColors.mmsBadge),
      MessageType.rcs => ('RCS', AppColors.rcsBadge),
      _ => ('SMS', AppColors.smsBadge),
    };

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        decoration: BoxDecoration(
          color: isMe
              ? Colors.white.withOpacity(0.18)
              : color.withOpacity(0.13),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isMe ? Colors.white.withOpacity(0.85) : color,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

class _ReadReceipt extends StatelessWidget {
  final MessageStatus status;

  const _ReadReceipt({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dimColor = theme.colorScheme.onSurface.withOpacity(0.35);
    const activeColor = AppColors.rcsBadge;

    final (icon, color, label) = switch (status) {
      MessageStatus.sending => (Icons.access_time_rounded, dimColor, 'Sending'),
      MessageStatus.sent => (Icons.check_rounded, dimColor, 'Sent'),
      MessageStatus.delivered =>
        (Icons.done_all_rounded, dimColor, 'Delivered'),
      MessageStatus.read => (Icons.done_all_rounded, activeColor, 'Read'),
      MessageStatus.failed => (Icons.error_outline_rounded, Colors.red, 'Failed'),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(fontSize: 10.5, color: color),
        ),
      ],
    );
  }
}

class _ReactionRow extends StatelessWidget {
  final List<String> reactions;

  const _ReactionRow({required this.reactions});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A40) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: reactions
            .map((r) => Text(r, style: const TextStyle(fontSize: 13)))
            .toList(),
      ),
    );
  }
}

class DateSeparator extends StatelessWidget {
  final DateTime date;

  const DateSeparator({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(child: Divider(color: theme.dividerColor)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              TimeUtils.formatDateSeparator(date),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.45),
                fontWeight: FontWeight.w500,
                fontSize: 11.5,
                letterSpacing: 0.3,
              ),
            ),
          ),
          Expanded(child: Divider(color: theme.dividerColor)),
        ],
      ),
    );
  }
}
