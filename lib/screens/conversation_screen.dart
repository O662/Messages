import 'dart:async';
import 'package:flutter/material.dart';
import '../models/conversation.dart';
import '../models/message.dart';
import '../services/sms_service.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/message_bubble.dart';

class ConversationScreen extends StatefulWidget {
  final Conversation conversation;

  const ConversationScreen({super.key, required this.conversation});

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late List<Message> _messages;
  bool _showSendButton = false;
  bool _showTypingIndicator = false;
  bool _loadingMessages = false;
  late AnimationController _typingController;

  StreamSubscription<void>? _changesSub;
  Timer? _debounce;

  // ListView is reverse:true so pixel 0 = newest messages (bottom visually)
  bool get _isAtBottom =>
      !_scrollController.hasClients ||
      _scrollController.position.pixels <= 80;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _messages = List.from(widget.conversation.messages);
    _inputController.addListener(_onInputChanged);

    _typingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);

    if (widget.conversation.isFromDevice) {
      _loadRealMessages();
      _changesSub = SmsService.changes.listen(
        (_) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 500), _refreshMessages);
        },
        onError: (_) {},
      );
    } else {
      _showTypingAfterDelay();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.conversation.isFromDevice) {
      _refreshMessages();
    }
  }

  Future<void> _loadRealMessages() async {
    setState(() => _loadingMessages = true);
    try {
      final msgs = await SmsService.getMessagesForThread(widget.conversation.id);
      if (mounted) setState(() => _messages = msgs);
    } finally {
      if (mounted) setState(() => _loadingMessages = false);
    }
  }

  Future<void> _refreshMessages() async {
    final wasAtBottom = _isAtBottom;
    final msgs = await SmsService.getMessagesForThread(widget.conversation.id);
    if (!mounted) return;
    setState(() => _messages = msgs);
    if (wasAtBottom) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  void _showTypingAfterDelay() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) setState(() => _showTypingIndicator = true);
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) setState(() => _showTypingIndicator = false);
      });
    });
  }

  void _onInputChanged() {
    final hasText = _inputController.text.trim().isNotEmpty;
    if (hasText != _showSendButton) {
      setState(() => _showSendButton = hasText);
    }
  }

  void _sendMessage() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    final msg = Message(
      id: 'new_${DateTime.now().millisecondsSinceEpoch}',
      body: text,
      timestamp: DateTime.now(),
      isFromMe: true,
      type: widget.conversation.messageType,
      status: MessageStatus.sending,
    );

    setState(() {
      _messages.add(msg);
      _inputController.clear();
    });

    // Scroll to bottom
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _changesSub?.cancel();
    _debounce?.cancel();
    _inputController.dispose();
    _scrollController.dispose();
    _typingController.dispose();
    super.dispose();
  }

  List<Widget> _buildMessageItems() {
    final items = <Widget>[];

    for (int i = 0; i < _messages.length; i++) {
      final msg = _messages[i];

      // Date separator
      if (i == 0 ||
          !TimeUtils.isSameDay(msg.timestamp, _messages[i - 1].timestamp)) {
        items.add(DateSeparator(date: msg.timestamp));
      }

      final isLast = i == _messages.length - 1;
      final nextIsOtherSender =
          isLast || _messages[i + 1].isFromMe != msg.isFromMe;

      items.add(MessageBubble(
        key: ValueKey(msg.id),
        message: msg,
        showTail: nextIsOtherSender,
      ));
    }

    if (_showTypingIndicator) {
      items.add(_TypingIndicator(controller: _typingController));
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final avatarColor = AppColors.avatarFor(widget.conversation.name);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D0D14) : const Color(0xFFF4F4F8),
      appBar: AppBar(
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Hero(
              tag: 'avatar_${widget.conversation.id}',
              child: CircleAvatar(
                radius: 20,
                backgroundColor: avatarColor,
                child: Text(
                  widget.conversation.name[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.conversation.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    widget.conversation.phoneNumber,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.45),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.call_outlined),
            onPressed: () {},
            tooltip: 'Call',
          ),
          IconButton(
            icon: const Icon(Icons.videocam_outlined),
            onPressed: () {},
            tooltip: 'Video call',
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          _MessageTypeBanner(type: widget.conversation.messageType),
          Expanded(
            child: _loadingMessages
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    controller: _scrollController,
                    reverse: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: _buildMessageItems().reversed.toList(),
                  ),
          ),
          _InputBar(
            controller: _inputController,
            showSendButton: _showSendButton,
            onSend: _sendMessage,
            conversationType: widget.conversation.messageType,
          ),
        ],
      ),
    );
  }
}

class _MessageTypeBanner extends StatelessWidget {
  final MessageType type;

  const _MessageTypeBanner({required this.type});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (label, color, icon) = switch (type) {
      MessageType.sms => (
          'SMS · Standard text messaging',
          AppColors.smsBadge,
          Icons.sms_outlined,
        ),
      MessageType.mms => (
          'MMS · Multimedia messaging',
          AppColors.mmsBadge,
          Icons.perm_media_outlined,
        ),
      MessageType.rcs => (
          'RCS · Rich Communication Services',
          AppColors.rcsBadge,
          Icons.chat_bubble_outline_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      color: color.withOpacity(0.07),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  final AnimationController controller;

  const _TypingIndicator({required this.controller});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1F2030) : const Color(0xFFEEEEF5);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 56, 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                return AnimatedBuilder(
                  animation: controller,
                  builder: (context, _) {
                    final delay = i * 0.15;
                    final value = (controller.value - delay).clamp(0.0, 1.0);
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: Transform.translate(
                        offset: Offset(0, -4 * value),
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.5 + 0.4 * value),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool showSendButton;
  final VoidCallback onSend;
  final MessageType conversationType;

  const _InputBar({
    required this.controller,
    required this.showSendButton,
    required this.onSend,
    required this.conversationType,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final barColor = isDark ? const Color(0xFF111120) : Colors.white;

    final (typeColor, typeLabel) = switch (conversationType) {
      MessageType.sms => (AppColors.smsBadge, 'SMS'),
      MessageType.mms => (AppColors.mmsBadge, 'MMS'),
      MessageType.rcs => (AppColors.rcsBadge, 'RCS'),
    };

    return Container(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 10,
        bottom: MediaQuery.of(context).padding.bottom + 10,
      ),
      decoration: BoxDecoration(
        color: barColor,
        border: Border(
          top: BorderSide(
            color: isDark
                ? const Color(0xFF2A2A3A)
                : const Color(0xFFE8E8F0),
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            icon: const Icon(Icons.attach_file_rounded),
            onPressed: () {},
            style: IconButton.styleFrom(
              foregroundColor: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
            tooltip: 'Attach',
          ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              child: TextField(
                controller: controller,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Message via $typeLabel…',
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xFF1C1C28)
                      : const Color(0xFFF0F0F6),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: child,
            ),
            child: showSendButton
                ? IconButton(
                    key: const ValueKey('send'),
                    onPressed: onSend,
                    icon: const Icon(Icons.send_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: typeColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(10),
                    ),
                  )
                : IconButton(
                    key: const ValueKey('emoji'),
                    onPressed: () {},
                    icon: Icon(
                      Icons.sentiment_satisfied_alt_outlined,
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
