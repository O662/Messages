import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/conversation.dart';
import '../services/sms_service.dart';
import '../widgets/conversation_tile.dart';
import 'conversation_screen.dart';
import 'overview_screen.dart';

class ChatsListScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;

  const ChatsListScreen({super.key, required this.onToggleTheme});

  @override
  State<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends State<ChatsListScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _filter = 'All';
  bool _searchExpanded = false;
  final FocusNode _searchFocus = FocusNode();
  late AnimationController _searchAnim;
  late Animation<double> _searchOpacity;

  static const _filters = ['All', 'Unread', 'Unanswered', 'Important', 'Promotions', '2-Factor'];

  List<Conversation> _conversations = [];
  bool _isLoading = true;
  bool _permissionDenied = false;
  String? _loadError;

  StreamSubscription<void>? _changesSub;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchController.addListener(() => setState(() => _query = _searchController.text));
    _searchAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _searchOpacity = CurvedAnimation(parent: _searchAnim, curve: Curves.easeOut);
    _loadConversations();
    _changesSub = SmsService.changes.listen(
      (_) {
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 500), _loadConversations);
      },
      onError: (_) {}, // no-op if native channel unavailable (e.g. before full rebuild)
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadConversations();
  }

  Future<void> _loadConversations() async {
    setState(() { _loadError = null; _permissionDenied = false; });
    await Permission.contacts.request();
    final status = await Permission.sms.request();
    if (!status.isGranted) {
      if (mounted) setState(() { _isLoading = false; _permissionDenied = true; });
      return;
    }
    try {
      final convs = await SmsService.getConversations();
      if (mounted) setState(() { _conversations = convs; _isLoading = false; });
    } catch (e) {
      if (mounted) {
        setState(() {
          _conversations = [];
          _isLoading = false;
          _loadError = e.toString();
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _changesSub?.cancel();
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    _searchAnim.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() => _searchExpanded = !_searchExpanded);
    if (_searchExpanded) {
      _searchAnim.forward();
      _searchFocus.requestFocus();
    } else {
      _searchAnim.reverse();
      _searchController.clear();
      _searchFocus.unfocus();
    }
  }

  List<Conversation> get _filtered {
    var list = List<Conversation>.from(_conversations);

    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      list = list
          .where((c) =>
              c.name.toLowerCase().contains(q) ||
              (c.lastMessage?.body.toLowerCase().contains(q) ?? false))
          .toList();
    }

    list = switch (_filter) {
      'Unread' => list.where((c) => c.unreadCount > 0).toList(),
      'Unanswered' => list.where((c) => c.lastMessage != null && !c.lastMessage!.isFromMe).toList(),
      'Important' => list.where((c) => c.isImportant).toList(),
      'Promotions' => list.where((c) => c.isPromotion).toList(),
      '2-Factor' => list.where((c) => c.is2Factor).toList(),
      _ => list,
    };

    list.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      final ta = a.lastMessage?.timestamp ?? DateTime(0);
      final tb = b.lastMessage?.timestamp ?? DateTime(0);
      return tb.compareTo(ta);
    });

    return list;
  }

  void _openConversation(Conversation c) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, _) =>
            ConversationScreen(conversation: c),
        transitionsBuilder: (context, animation, secondary, child) {
          final tween = Tween(begin: const Offset(1.0, 0.0), end: Offset.zero)
              .chain(CurveTween(curve: Curves.easeInOutCubic));
          final fade = CurvedAnimation(parent: animation, curve: Curves.easeIn);
          return SlideTransition(
            position: animation.drive(tween),
            child: FadeTransition(opacity: fade, child: child),
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final conversations = _filtered;

    final totalUnread =
        _conversations.fold(0, (sum, c) => sum + c.unreadCount);

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            floating: true,
            snap: true,
            forceElevated: innerBoxIsScrolled,
            title: Row(
              children: [
                const Text('Messages'),
                if (totalUnread > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$totalUnread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.view_agenda_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OverviewScreen()),
                ),
                tooltip: 'Overview',
              ),
              IconButton(
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Icon(
                    _searchExpanded ? Icons.close_rounded : Icons.search_rounded,
                    key: ValueKey(_searchExpanded),
                  ),
                ),
                onPressed: _toggleSearch,
                tooltip: _searchExpanded ? 'Close search' : 'Search',
              ),
              IconButton(
                icon: Icon(isDark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined),
                onPressed: widget.onToggleTheme,
                tooltip: 'Toggle theme',
              ),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded),
                onPressed: () {},
                tooltip: 'More options',
              ),
            ],
          ),
        ],
        body: Column(
          children: [
            // Animated search bar
            FadeTransition(
              opacity: _searchOpacity,
              child: SizeTransition(
                sizeFactor: _searchOpacity,
                child: Padding(
                  padding:
                      const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocus,
                    decoration: InputDecoration(
                      hintText: 'Search conversations…',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () => _searchController.clear(),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
            // Filter chips
            _FilterRow(
              filters: _filters,
              selected: _filter,
              onSelect: (f) => setState(() => _filter = f),
            ),
            if (_permissionDenied) _PermissionBanner(onRetry: _loadConversations),
            if (_loadError != null)
              _ErrorBanner(error: _loadError!, onRetry: _loadConversations),
            const Divider(height: 1),
            // Conversation list
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : conversations.isEmpty
                      ? _EmptyState(query: _query, filter: _filter)
                      : ListView.separated(
                          itemCount: conversations.length,
                          separatorBuilder: (_, __) => const Divider(
                            indent: 74,
                            endIndent: 0,
                            height: 1,
                          ),
                          itemBuilder: (context, i) => ConversationTile(
                            conversation: conversations[i],
                            onTap: () => _openConversation(conversations[i]),
                          ),
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        tooltip: 'New message',
        child: const Icon(Icons.edit_outlined),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  final List<String> filters;
  final String selected;
  final ValueChanged<String> onSelect;

  const _FilterRow({
    required this.filters,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 50,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final f = filters[i];
          final isSelected = f == selected;
          return FilterChip(
            label: Text(f),
            selected: isSelected,
            onSelected: (_) => onSelect(f),
            showCheckmark: false,
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color: isSelected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface,
            ),
            selectedColor: theme.colorScheme.primary,
            backgroundColor: theme.colorScheme.surface,
            padding:
                const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
          );
        },
      ),
    );
  }
}

class _PermissionBanner extends StatelessWidget {
  final VoidCallback onRetry;

  const _PermissionBanner({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: theme.colorScheme.errorContainer,
      child: Row(
        children: [
          Icon(Icons.lock_outline_rounded,
              size: 16, color: theme.colorScheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'SMS permission denied — showing demo data.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: () => openAppSettings(),
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.onErrorContainer,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('Settings'),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorBanner({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: theme.colorScheme.errorContainer,
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded,
              size: 16, color: theme.colorScheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.onErrorContainer,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String query;
  final String filter;

  const _EmptyState({required this.query, required this.filter});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dimColor = theme.colorScheme.onSurface.withValues(alpha: 0.35);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 52, color: dimColor),
          const SizedBox(height: 16),
          Text(
            query.isNotEmpty
                ? 'No conversations match\n"$query"'
                : 'No $filter conversations',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(color: dimColor),
          ),
        ],
      ),
    );
  }
}
