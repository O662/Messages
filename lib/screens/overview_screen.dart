import 'dart:async';
import 'package:flutter/material.dart';
import '../models/conversation.dart';
import '../services/sms_service.dart';
import '../widgets/overview_card.dart';

class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key});

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen>
    with WidgetsBindingObserver {
  List<Conversation> _conversations = [];
  bool _isLoading = true;

  StreamSubscription<void>? _changesSub;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _changesSub = SmsService.changes.listen(
      (_) {
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 500), _load);
      },
      onError: (_) {}, // no-op if native channel unavailable (e.g. before full rebuild)
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _changesSub?.cancel();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final convs = await SmsService.getConversations();
    if (mounted) setState(() { _conversations = convs; _isLoading = false; });
  }

  void _remove(String id) =>
      setState(() => _conversations.removeWhere((c) => c.id == id));

  void _moveToEnd(String id) {
    setState(() {
      final i = _conversations.indexWhere((c) => c.id == id);
      if (i == -1) return;
      _conversations.add(_conversations.removeAt(i));
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Overview'),
        centerTitle: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _conversations.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.inbox_rounded,
                          size: 52,
                          color: cs.onSurface.withValues(alpha: 0.28)),
                      const SizedBox(height: 16),
                      Text(
                        'All caught up!',
                        style: theme.textTheme.bodyLarge?.copyWith(
                            color: cs.onSurface.withValues(alpha: 0.45)),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                      child: Row(
                        children: [
                          Icon(Icons.swipe_rounded,
                              size: 14,
                              color: cs.onSurface.withValues(alpha: 0.4)),
                          const SizedBox(width: 6),
                          Text(
                            'Swipe right = read  ·  left = delete  ·  up = later',
                            style: theme.textTheme.labelSmall?.copyWith(
                                color: cs.onSurface.withValues(alpha: 0.4)),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: _conversations.length,
                        itemBuilder: (context, i) {
                          final conv = _conversations[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: OverviewCard(
                              key: ValueKey(conv.id),
                              conversation: conv,
                              onMarkRead: () => _remove(conv.id),
                              onDelete: () => _remove(conv.id),
                              onLeaveUnread: () => _moveToEnd(conv.id),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}
