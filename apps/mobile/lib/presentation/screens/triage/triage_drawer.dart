import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';
import '../../../data/models/models.dart';
import '../../providers/providers.dart';

/// Conversation history sidebar drawer for the Triage chat screen.
/// Groups sessions by date (Today, Last 7 Days, Last 30 Days, Older)
/// with search, delete, and tap-to-load functionality.
class TriageConversationDrawer extends ConsumerStatefulWidget {
  final void Function(String sessionId) onConversationSelected;
  final VoidCallback onNewChat;

  const TriageConversationDrawer({
    super.key,
    required this.onConversationSelected,
    required this.onNewChat,
  });

  @override
  ConsumerState<TriageConversationDrawer> createState() => _TriageConversationDrawerState();
}

class _TriageConversationDrawerState extends ConsumerState<TriageConversationDrawer> {
  final _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    // Silently refresh history (no spinner if data already cached)
    Future.microtask(() {
      ref.read(triageHistoryProvider.notifier).loadHistory(silent: true);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _riskColor(String risk) {
    switch (risk) {
      case 'high':
      case 'emergency':
        return AppColors.riskHigh;
      case 'moderate':
        return AppColors.riskModerate;
      case 'low':
        return AppColors.riskLow;
      default:
        return AppColors.accent;
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (dt.isAfter(today)) {
      return DateFormat('h:mm a').format(dt);
    } else if (dt.isAfter(today.subtract(const Duration(days: 7)))) {
      return DateFormat('EEE').format(dt);
    }
    return DateFormat('MMM d').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(triageHistoryProvider);
    final chatState = ref.watch(triageChatProvider);

    return Drawer(
      backgroundColor: context.bgPrimary,
      width: MediaQuery.of(context).size.width * 0.70,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // ── Header (no icon, just title + close) ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Colors.white, AppColors.accent],
                      ).createShader(bounds),
                      child: Text(
                        'Conversations',
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: AppColors.grey600,
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      backgroundColor: context.cardColor,
                      padding: const EdgeInsets.all(6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ),

            // ── Compact New Chat ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: SizedBox(
                width: double.infinity,
                height: 34,
                child: OutlinedButton.icon(
                  onPressed: () {
                    widget.onNewChat();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.edit_note_rounded, size: 16),
                  label: const Text('New Chat'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    side: BorderSide(color: context.borderSubtle, width: 0.5),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, fontFamily: 'Inter'),
                  ),
                ),
              ),
            ),

            // ── Search ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: SizedBox(
                height: 36,
                child: TextField(
                  controller: _searchController,
                  onChanged: (q) {
                    setState(() => _isSearching = q.isNotEmpty);
                    ref.read(triageHistoryProvider.notifier).search(q);
                  },
                  style: TextStyle(color: context.textPrimary, fontSize: 12, fontFamily: 'Inter'),
                  decoration: InputDecoration(
                    hintText: 'Search...',
                    hintStyle: TextStyle(color: context.textHint, fontSize: 12),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 10, right: 6),
                      child: Icon(Icons.search_rounded, color: context.textHint, size: 16),
                    ),
                    prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                    suffixIcon: _isSearching
                      ? GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            setState(() => _isSearching = false);
                            ref.read(triageHistoryProvider.notifier).loadHistory();
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Icon(Icons.clear_rounded, color: context.textHint, size: 14),
                          ),
                        )
                      : null,
                    suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                    filled: true,
                    fillColor: context.cardColor,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 4),

            // ── Conversation List ──
            Expanded(
              child: historyState.when(
                data: (sessions) {
                  if (sessions.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _isSearching ? Icons.search_off_rounded : Icons.forum_outlined,
                            color: AppColors.darkBorder,
                            size: 36,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isSearching ? 'No results' : 'No chats yet',
                            style: TextStyle(color: context.textTertiary, fontSize: 12),
                          ),
                        ],
                      ),
                    );
                  }

                  final grouped = TriageHistoryNotifier.groupByDate(sessions);
                  return ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: grouped.entries.expand((entry) => [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
                        child: Text(
                          entry.key,
                          style: TextStyle(
                            color: AppColors.accent.withOpacity(0.5),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      ...entry.value.map((session) => _buildConversationTile(
                        session,
                        isActive: chatState.currentSessionId == session.id,
                      )),
                    ]).toList(),
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
                ),
                error: (e, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: AppColors.riskHigh, size: 24),
                      const SizedBox(height: 6),
                      Text('Error loading', style: TextStyle(color: AppColors.riskHigh.withOpacity(0.6), fontSize: 11)),
                      TextButton(
                        onPressed: () => ref.read(triageHistoryProvider.notifier).loadHistory(),
                        child: const Text('Retry', style: TextStyle(color: AppColors.accent, fontSize: 11)),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Sticky Back to Home ──
            Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: context.borderSubtle, width: 0.5),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
              child: InkWell(
                onTap: () {
                  Navigator.of(context).pop();
                  context.go('/home');
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.home_rounded, color: AppColors.grey600, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Home',
                        style: TextStyle(
                          color: context.textTertiary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'Inter',
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.arrow_forward_ios_rounded, color: context.textHint, size: 12),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationTile(TriageSessionSummary session, {bool isActive = false}) {
    return Dismissible(
      key: Key(session.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.riskHigh.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.riskHigh, size: 20),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: context.cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text('Delete Conversation', style: TextStyle(color: context.textPrimary, fontSize: 16)),
            content: const Text(
              'This will permanently delete this conversation and all messages.',
              style: TextStyle(color: AppColors.grey600, fontSize: 13),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel', style: TextStyle(color: AppColors.grey600)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete', style: TextStyle(color: AppColors.riskHigh)),
              ),
            ],
          ),
        ) ?? false;
      },
      onDismissed: (_) {
        ref.read(triageHistoryProvider.notifier).deleteSession(session.id);
        ref.read(triageChatProvider.notifier).deleteConversation(session.id);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              widget.onConversationSelected(session.id);
              Navigator.of(context).pop();
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary.withOpacity(0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: isActive
                  ? Border.all(color: AppColors.primary.withOpacity(0.3), width: 1)
                  : null,
              ),
              child: Row(
                children: [
                  // Chat icon
                  Icon(
                    isActive ? Icons.chat_rounded : Icons.chat_bubble_outline_rounded,
                    color: isActive ? AppColors.accent : AppColors.darkBorder,
                    size: 16,
                  ),
                  const SizedBox(width: 10),
                  // Title and time
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isActive ? context.textPrimary : context.textSecondary,
                            fontSize: 13,
                            fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                            fontFamily: 'Inter',
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatTime(session.sessionStart),
                          style: TextStyle(color: context.textTertiary, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  // Risk indicator dot
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _riskColor(session.riskLevel),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
