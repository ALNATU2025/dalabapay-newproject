// lib/presentation/screens/notifications/notifications_screen.dart
// Notifications: GET /api/notifications, mark read, mark all read and
// delete. Filters (All / Transactions / Offers / Security), grouped by day,
// with actions on the card: "View receipt" for a payment and "Not me /
// It was me" for a sign-in alert.
import 'package:flutter/material.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/async_view.dart';
import '../../widgets/transaction_widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _Item {
  final String id;
  final String title;
  final String body;
  final String kind;
  final DateTime date;
  final Map<String, dynamic> data;
  bool read;
  _Item(Map<String, dynamic> j)
      : id = str(j['id']),
        data = asMap(j['data']),
        title = str(j['title']),
        body = str(j['body']),
        kind = str(j['kind']),
        date = parseDate(j['createdAt']),
        read = j['read'] == true;
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final List<_Item> _items = [];
  bool _loading = true;
  bool _hasMore = false;
  int _page = 1;
  String _filter = 'All';

  static const _filters = ['All', 'Transactions', 'Offers', 'Security'];
  static bool _inFilter(String filter, String kind) => switch (filter) {
        'Transactions' => const {'payment', 'wallet', 'commission', 'referral'}.contains(kind),
        'Offers' => const {'promo', 'general'}.contains(kind),
        'Security' => kind == 'security',
        _ => true,
      };
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    try {
      final r = asMap(await api.get('/api/notifications',
          query: {'page': more ? _page + 1 : 1, 'limit': 30}));
      if (!mounted) return;
      setState(() {
        if (!more) _items.clear();
        _items.addAll(itemsOf(r).map(_Item.new));
        _page = more ? _page + 1 : 1;
        _hasMore = r['hasMore'] == true;
        _loading = false;
        _error = null;
      });
      Session.instance.unread.value = toInt(r['unread']);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e;
      });
    }
  }

  void _syncUnread() =>
      Session.instance.unread.value = _items.where((i) => !i.read).length;

  Future<void> _markAllRead() async {
    setState(() {
      for (final i in _items) {
        i.read = true;
      }
    });
    _syncUnread();
    await runWithFeedback(context, () => api.post('/api/notifications/read-all'));
  }

  (IconData, Color, Color, String) _style(String kind) => switch (kind) {
        'payment' => (DPIcons.checkCircle, DP.green, DP.mint, 'Payment Success'),
        'wallet' => (DPIcons.downLeft, DP.green, DP.mint, 'Wallet Funded'),
        'promo' => (DPIcons.gift, DP.amber, DP.amberBg, 'Promotion'),
        'commission' => (DPIcons.sparkle, DP.green, DP.mint, 'Earnings'),
        'referral' => (DPIcons.referral, DP.green, DP.mint, 'Referral'),
        'security' => (DPIcons.shieldCheck, DP.red, DP.redBg, 'Security'),
        _ => (DPIcons.bell, DP.navyIcon, DP.blueTint, 'General'),
      };

  void _open(_Item it) {
    _markRead(it);
    final s = _style(it.kind);
    showModalBottomSheet(
      context: context,
      backgroundColor: DP.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DP.rXl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DPSheetHandle(),
              const SizedBox(height: 12),
              Row(
                children: [
                  DPIconBadge(s.$1, color: s.$2, background: s.$3, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.title, style: DP.title),
                        const SizedBox(height: 2),
                        Text(
                          '${s.$4} · ${dateTimeLabel(it.date)}',
                          style: DP.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(it.body, style: DP.body.copyWith(height: 1.5)),
              const SizedBox(height: 24),
              DPButton(label: 'Close', onPressed: () => Navigator.pop(ctx)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(_Item it) async {
    final ok = await dpDialog(
      context,
      title: 'Delete Notification',
      message:
          'Are you sure you want to delete this notification? This action cannot be undone.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      tone: DPTone.error,
      destructive: true,
    );
    if (ok != true || !mounted) return;
    final index = _items.indexOf(it);
    setState(() => _items.remove(it));
    _syncUnread();
    try {
      await api.delete('/api/notifications/${it.id}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _items.insert(index.clamp(0, _items.length).toInt(), it));
      dpSnack(context, errorMessage(e), error: true);
    }
  }

  Future<void> _viewReceipt(_Item it) async {
    _markRead(it);
    final id = str(it.data['transactionId']);
    try {
      final tx = asMap(await api.get('/api/transactions/$id'));
      if (mounted) await showTransactionReceipt(context, tx);
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    }
  }

  void _markRead(_Item it) {
    if (it.read) return;
    setState(() => it.read = true);
    _syncUnread();
    api.patch('/api/notifications/${it.id}/read').catchError((_) => null);
  }

  /// "Not me" on a sign-in alert: change the password, which signs every
  /// other phone out.
  Future<void> _notMe(_Item it) async {
    _markRead(it);
    final ok = await dpDialog(
      context,
      title: 'Secure your account',
      message: 'Change your password now. Every other phone signed in to your account will be signed out. Then change your PIN too.',
      confirmLabel: 'Change password',
      cancelLabel: 'Cancel',
      tone: DPTone.error,
    );
    if (ok == true && mounted) Navigator.pushNamed(context, '/change-password');
  }

  @override
  Widget build(BuildContext context) {
    final unread = _items.where((i) => !i.read).length;
    final shown = _items.where((i) => _inFilter(_filter, i.kind)).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            const DPTopBar(title: 'Notifications'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: DP.caption.copyWith(color: DP.inkSoft, fontSize: 13),
                        children: unread == 0
                            ? const [TextSpan(text: 'You\'re all caught up')]
                            : [
                                const TextSpan(text: 'You have '),
                                TextSpan(text: '$unread unread', style: TextStyle(fontWeight: FontWeight.w700, color: DP.ink)),
                              ],
                      ),
                    ),
                  ),
                  if (unread > 0)
                    Material(
                      color: DP.blueTint,
                      borderRadius: BorderRadius.circular(DP.rPill),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(DP.rPill),
                        onTap: _markAllRead,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          child: Text('Mark all read', style: TextStyle(color: DP.navyInk, fontSize: 13, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  for (final f in _filters)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: DPChip(
                        label: f,
                        selected: _filter == f,
                        height: 36,
                        onTap: () => setState(() => _filter = f),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: _loading
                  ? const SingleChildScrollView(child: DPLoading.list(rows: 6))
                  : _error != null && _items.isEmpty
                  ? DPLoadError(error: _error, onRetry: _load)
                  : shown.isEmpty
                  ? Center(
                      child: DPEmptyState(
                        icon: DPIcons.bell,
                        title: _items.isEmpty ? 'No notifications yet' : 'Nothing here',
                        message: _items.isEmpty ? 'Your notifications will appear here' : 'No ${_filter.toLowerCase()} notifications yet.',
                        animated: true,
                      ),
                    )
                  : RefreshIndicator(
                      color: DP.green,
                      onRefresh: _load,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: shown.length + (_hasMore ? 1 : 0) + 1,
                        itemBuilder: (_, i) {
                          if (i == shown.length + (_hasMore ? 1 : 0)) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: Text('Swipe left on a notification to delete it', textAlign: TextAlign.center, style: DP.caption.copyWith(fontSize: 12)),
                            );
                          }
                          if (i >= shown.length) {
                            return Center(
                              child: DPTextLink(label: 'Load more', onTap: () => _load(more: true)),
                            );
                          }
                          final it = shown[i];
                          final newDay = i == 0 || !sameDay(it.date, shown[i - 1].date);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (newDay)
                                Padding(
                                  padding: EdgeInsets.fromLTRB(2, i == 0 ? 6 : 16, 2, 8),
                                  child: Semantics(
                                    header: true,
                                    child: Text(
                                      dayLabel(it.date).toUpperCase(),
                                      style: DP.tiny.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.8),
                                    ),
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: DPAppear(delay: DPMotion.stagger(i), child: _buildItem(it)),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(_Item it) {
    final card = it.kind == 'promo' ? _offerCard(it) : _plainCard(it);
    return Dismissible(
      key: ObjectKey(it),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        await _delete(it);
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: DP.redBg,
          borderRadius: BorderRadius.circular(DP.rXl),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: DP.red),
      ),
      child: card,
    );
  }

  /// Offers: a navy-to-green card.
  Widget _offerCard(_Item it) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: DP.heroGradient,
          borderRadius: BorderRadius.circular(DP.rXl),
          boxShadow: DP.glow(DP.navy, strength: 0.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(DP.rXl),
          onTap: () => _open(it),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('OFFER', style: TextStyle(color: Color(0xFFCFE0FF), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                          const Spacer(),
                          if (!it.read)
                            Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(it.title, style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(it.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFDDE8FF), fontSize: 12.5, height: 1.4)),
                      const SizedBox(height: 8),
                      Text(timeAgo(it.date), style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _plainCard(_Item it) {
    final txId = str(it.data['transactionId']);
    final t = it.title.toLowerCase();
    final signIn = it.kind == 'security' && (it.data['event'] == 'new_device' || t.contains('signed in') || t.contains('sign-in'));
    // Red only for warnings (sign-ins, wrong passwords, locks); other
    // security notes (PIN changed) stay calm navy.
    final alarm = signIn || t.contains('fail') || t.contains('lock');
    final s = it.kind == 'security' && !alarm ? (DPIcons.shieldCheck, DP.navyIcon, DP.blueTint, 'Security') : _style(it.kind);
    Widget action(String label, {required VoidCallback onTap, Color? bg, Color? fg, bool outline = false}) => Material(
          color: bg ?? DP.surface,
          borderRadius: BorderRadius.circular(DP.rSm),
          child: InkWell(
            borderRadius: BorderRadius.circular(DP.rSm),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: outline ? BoxDecoration(borderRadius: BorderRadius.circular(DP.rSm), border: Border.all(color: DP.border)) : null,
              child: Text(label, style: TextStyle(color: fg ?? DP.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
          ),
        );
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: it.read ? DP.surface.withValues(alpha: DP.isDark ? 0.55 : 0.6) : DP.surface,
          borderRadius: BorderRadius.circular(DP.rXl),
          border: Border.all(color: it.read ? DP.borderSoft : DP.border),
          boxShadow: it.read
              ? null
              : [BoxShadow(color: const Color(0xFF10255A).withValues(alpha: DP.isDark ? 0.3 : 0.08), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(DP.rXl),
          onTap: () => _open(it),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: s.$3, borderRadius: BorderRadius.circular(14)),
                      child: Icon(s.$1, color: s.$2, size: 20),
                    ),
                    if (!it.read)
                      Positioned(
                        left: -6,
                        top: -2,
                        child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: DP.blue, shape: BoxShape.circle)),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              it.title,
                              style: DP.bodyStrong.copyWith(fontWeight: it.read ? FontWeight.w600 : FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(_clock(it.date), style: DP.caption.copyWith(fontSize: 11)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        it.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: DP.caption.copyWith(color: it.read ? DP.muted : DP.inkSoft, fontSize: 13, height: 1.4),
                      ),
                      if (txId.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () => _viewReceipt(it),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text('View receipt', style: TextStyle(color: DP.navyInk, fontSize: 12.5, fontWeight: FontWeight.w700, decoration: TextDecoration.underline)),
                          ),
                        ),
                      ],
                      if (signIn && !it.read) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            action('Not me', onTap: () => _notMe(it), bg: DP.red, fg: Colors.white),
                            const SizedBox(width: 8),
                            action('It was me', onTap: () => _markRead(it), outline: true),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "9:41" today and yesterday, otherwise "3 Dec".
  static String _clock(DateTime d) {
    final now = DateTime.now();
    if (now.difference(d).inDays < 2) {
      return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day} ${m[d.month - 1]}';
  }
}
