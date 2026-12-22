// lib/presentation/screens/transactions/transactions_screen.dart
// History tab: a 30-day summary card (GET /api/transactions/summary; tap it
// for the full charts) and the list (GET /api/transactions) with money in /
// out, status, type, date and search filters, loaded a page at a time and
// grouped into one card per day.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/async_view.dart';
import '../../widgets/transaction_widgets.dart';
import '../../widgets/transactions_dashboard.dart';
import '../../widgets/nav_center.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _searchController = TextEditingController();
  String _selectedFilter = 'All';
  DateTimeRange? _range;
  bool _showCharts = false;
  Map<String, dynamic>? _summary;

  static const _statusChips = ['All', 'Money in', 'Money out', 'Pending', 'Failed'];
  static const _typeChips = [
    'Airtime Purchase',
    'Data Purchase',
    'Cable TV Purchase',
    'Electricity Purchase',
    'Education Purchase',
    'Insurance Purchase',
    'Transfer',
    'Fund Wallet',
    'Commission Credit',
  ];

  /// Filter chip → API query.
  static const _statusQuery = {
    'Pending': 'pending',
    'Failed': 'failed',
  };
  static const _directionQuery = {
    'Money in': 'credit',
    'Money out': 'debit',
  };
  static const _typeQuery = {
    'Airtime Purchase': 'airtime,international',
    'Data Purchase': 'data',
    'Cable TV Purchase': 'cable',
    'Electricity Purchase': 'electricity',
    'Education Purchase': 'education',
    'Insurance Purchase': 'insurance',
    'Transfer': 'transfer_out,transfer_in',
    'Fund Wallet': 'wallet_funding',
    'Commission Credit': 'commission,commission_withdrawal,referral_bonus',
  };

  final List<Map<String, dynamic>> _items = [];
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;
  Timer? _debounce;
  int _requestId = 0;
  int _dashToken = 0; // bump to reload the dashboard

  @override
  void initState() {
    super.initState();
    _reload();
    _loadSummary();
    Session.instance.refreshQuietly();
  }

  Future<void> _loadSummary() async {
    try {
      final r = asMap(await api.get('/api/transactions/summary', query: {'period': '30d'}));
      if (mounted) setState(() => _summary = r);
    } catch (_) {
      // The card shows dashes; the list still works.
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _query(int page, {int limit = 20}) {
    final type = _typeQuery[_selectedFilter];
    return {
      'page': page,
      'limit': limit,
      'status': _statusQuery[_selectedFilter],
      'direction': _directionQuery[_selectedFilter],
      'type': type,
      if (_selectedFilter == 'Commission Credit') 'wallet': 'all',
      'q': _searchController.text.trim(),
      if (_range != null) 'from': isoDay(_range!.start),
      if (_range != null) 'to': isoDay(_range!.end),
    };
  }

  /// Reloads the list and the dashboard (after a refresh or a payment).
  Future<void> _reloadAll() {
    setState(() => _dashToken++);
    _loadSummary();
    return _reload();
  }

  Future<void> _reload() async {
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = asMap(await api.get('/api/transactions', query: _query(1)));
      if (!mounted || id != _requestId) return;
      setState(() {
        _items
          ..clear()
          ..addAll(itemsOf(r));
        _page = 1;
        _hasMore = r['hasMore'] == true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _loading = false;
        _error = e;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    final id = _requestId;
    setState(() => _loadingMore = true);
    try {
      final r = asMap(await api.get('/api/transactions', query: _query(_page + 1)));
      if (!mounted || id != _requestId) return;
      setState(() {
        _items.addAll(itemsOf(r));
        _page += 1;
        _hasMore = r['hasMore'] == true;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      dpSnack(context, errorMessage(e), error: true);
    }
  }

  void _setFilter(String f) {
    setState(() => _selectedFilter = f);
    _reload();
  }

  void _onSearchChanged() {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _reload);
  }

  Future<void> _export() async {
    try {
      final r = await api.get('/api/transactions', query: _query(1, limit: 100));
      final rows = itemsOf(r);
      if (rows.isEmpty) {
        if (mounted) dpSnack(context, 'Nothing to export');
        return;
      }
      String esc(Object? v) => '"${'${v ?? ''}'.replaceAll('"', '""')}"';
      final b = StringBuffer('Date,Reference,Description,Type,Status,Amount,Direction\n');
      for (final t in rows) {
        b.writeln([
          dateTimeLabel(parseDate(t['createdAt'])),
          t['reference'],
          t['description'],
          transactionTypeLabel(str(t['type'])),
          DPStatus.labelFor(str(t['status'])),
          toDouble(t['amount']).toStringAsFixed(2),
          t['direction'],
        ].map(esc).join(','));
      }
      await Share.share(b.toString(), subject: 'Dalabapay transactions');
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    }
  }

  Future<void> _selectDateRange() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: _range,
    );
    if (r != null) {
      setState(() => _range = r);
      _reload();
    }
  }

  void _onNavTap(int i) {
    if (i == 1) return;
    Navigator.of(context).maybePop(
      const ['home', 'transactions', 'services', 'profile'][i],
    );
  }

  /// Loaded rows grouped by day, newest first.
  List<List<Map<String, dynamic>>> get _days {
    final out = <List<Map<String, dynamic>>>[];
    for (final t in _items) {
      final d = parseDate(t['createdAt']);
      if (out.isEmpty || !sameDay(d, parseDate(out.last.first['createdAt']))) {
        out.add([t]);
      } else {
        out.last.add(t);
      }
    }
    return out;
  }

  /// Net of the day's completed payments, e.g. "−₦43,500" or "+₦48,750".
  static (String, bool) _dayNet(List<Map<String, dynamic>> rows) {
    double net = 0;
    for (final t in rows) {
      if (DPStatus.labelFor(t['status'] as String?) != 'Successful') continue;
      final a = toDouble(t['amount']);
      net += txIsCredit(t) ? a : -a;
    }
    final code = rows.isEmpty ? null : txCurrency(rows.first);
    return ('${net > 0 ? '+' : (net < 0 ? '−' : '')}${DP.moneyIn(net.abs(), code, decimals: false)}', net > 0);
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final days = _days;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DPTopBar(
              title: 'History',
              actionLabel: 'Export',
              onAction: _export,
            ),
            Expanded(
              child: RefreshIndicator(
                color: DP.green,
                onRefresh: () async {
                  await Session.instance.refreshQuietly();
                  await _reloadAll();
                },
                child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.pixels > n.metrics.maxScrollExtent - 300) {
                    _loadMore();
                  }
                  return false;
                },
                child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DPAppear(scaleFrom: 0.97, child: _buildSummaryCard()),
                          AnimatedSize(
                            duration: DPMotion.base,
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: _showCharts
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 18),
                                    child: TransactionsDashboard(refreshToken: _dashToken),
                                  )
                                : const SizedBox(width: double.infinity),
                          ),
                          const SizedBox(height: 14),
                          _buildSearchAndFilters(),
                        ],
                      ),
                    ),
                  ),
                  if (_loading && items.isEmpty)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: DPSkeletonList(rows: 6, card: false),
                      ),
                    )
                  else if (_error != null && items.isEmpty)
                    SliverToBoxAdapter(
                      child: DPLoadError(error: _error, onRetry: _reload),
                    )
                  else if (items.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: DPEmptyState(
                          icon: DPIcons.receipt,
                          title: 'No matching transactions',
                          message: 'Try a different search or filter.',
                          actionLabel: 'Clear filters',
                          onAction: () {
                            setState(() {
                              _selectedFilter = 'All';
                              _searchController.clear();
                              _range = null;
                            });
                            _reload();
                          },
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, i) => _buildDay(days[i]),
                          childCount: days.length,
                        ),
                      ),
                    ),
                  if (_loadingMore)
                    const SliverToBoxAdapter(child: DPLoading(padding: 16)),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(24, 12, 24, 28),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        'Tap any row for the receipt, to share it or report a problem.',
                        textAlign: TextAlign.center,
                        style: DP.caption,
                      ),
                    ),
                  ),
                ],
              ),
              ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavCenter.bar(
        index: 1,
        onCenter: () => Navigator.pushNamed(context, NavCenter.route).then((_) {
          if (mounted) _reloadAll();
        }),
        onTap: _onNavTap,
      ),
    );
  }

  /// One day: "TODAY  −₦43,500" over a card holding that day's rows.
  Widget _buildDay(List<Map<String, dynamic>> rows) {
    final (net, up) = _dayNet(rows);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    dayLabel(parseDate(rows.first['createdAt'])).toUpperCase(),
                    style: DP.tiny.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.8),
                  ),
                ),
              ),
              Text(
                net,
                style: DP.tiny.copyWith(
                  fontWeight: FontWeight.w700,
                  color: up ? DP.green : DP.muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          decoration: BoxDecoration(
            color: DP.surface.withValues(alpha: DP.isDark ? 0.85 : 0.88),
            borderRadius: BorderRadius.circular(DP.rXl + 2),
            border: Border.all(color: DP.isDark ? DP.border : Colors.white),
            boxShadow: [BoxShadow(color: const Color(0xFF10255A).withValues(alpha: DP.isDark ? 0.25 : 0.06), blurRadius: 18, offset: const Offset(0, 6))],
          ),
          child: Column(
            children: [
              for (var j = 0; j < rows.length; j++) ...[
                if (j > 0) Divider(height: 1, color: DP.borderSoft),
                TransactionRow(tx: rows[j], detailed: true, history: true),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Navy-to-green card: money in and out over the last 30 days and the top
  /// three things the money went on. Tap it for the full charts.
  Widget _buildSummaryCard() {
    final s = _summary;
    final code = s == null ? null : str(s['currency']);
    String m(String k) => s == null ? '—' : DP.moneyIn(toDouble(s[k]), code, decimals: false);
    final cats = s == null ? const <Map<String, dynamic>>[] : asList(s['categories']).map(asMap).take(3).toList();
    const catColors = [Color(0xFFF5B84B), Color(0xFF7CB2FF), Color(0xFF7CF0C1)];
    return Semantics(
      button: true,
      label: 'Last 30 days: money in ${m('moneyIn')}, money out ${m('moneyOut')}. ${_showCharts ? 'Hide' : 'Show'} charts',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
            gradient: DP.heroGradient,
            borderRadius: BorderRadius.circular(DP.rXxl - 2),
            boxShadow: DP.glow(DP.navy, strength: 0.7),
          ),
          child: Material(type: MaterialType.transparency, child: InkWell(
            borderRadius: BorderRadius.circular(DP.rXxl - 2),
            onTap: () => setState(() => _showCharts = !_showCharts),
            child: Stack(
              children: [
                Positioned(
                  right: -18,
                  top: -14,
                  child: Opacity(opacity: 0.12, child: DPLogoMark(size: 120)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Last 30 days', style: TextStyle(color: Color(0xFFCFE0FF), fontSize: 13, fontWeight: FontWeight.w500)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(DP.rPill)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_showCharts ? 'Hide charts' : 'See charts', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                                const SizedBox(width: 2),
                                Icon(_showCharts ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 16, color: Colors.white),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _figure('Money in', s == null ? '—' : '+${m('moneyIn')}', const Color(0xFF7CF0C1))),
                          const SizedBox(width: 12),
                          Expanded(child: _figure('Money out', s == null ? '—' : '−${m('moneyOut')}', Colors.white)),
                        ],
                      ),
                      if (cats.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(DP.rPill),
                          child: Container(
                            height: 8,
                            color: Colors.white.withValues(alpha: 0.15),
                            child: Row(
                              children: [
                                for (var i = 0; i < cats.length; i++)
                                  Expanded(
                                    flex: (toDouble(cats[i]['share']) * 10).round().clamp(1, 1000),
                                    child: Container(color: catColors[i]),
                                  ),
                                Expanded(
                                  flex: ((100 - cats.fold<double>(0, (a, c) => a + toDouble(c['share']))) * 10).round().clamp(0, 1000),
                                  child: const SizedBox(),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 14,
                          runSpacing: 4,
                          children: [
                            for (var i = 0; i < cats.length; i++)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(width: 8, height: 8, decoration: BoxDecoration(color: catColors[i], borderRadius: BorderRadius.circular(2))),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${str(cats[i]['label'])} ${toDouble(cats[i]['share']).round()}%',
                                    style: const TextStyle(color: Color(0xFFDDE8FF), fontSize: 11.5),
                                  ),
                                ],
                              ),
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

  Widget _figure(String label, String value, Color color) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFFCFE0FF), fontSize: 12)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      );

  Widget _buildSearchAndFilters() {
    String fmt(DateTime d) {
      const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${d.day} ${m[d.month - 1]} ${d.year}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          onChanged: (_) => _onSearchChanged(),
          textInputAction: TextInputAction.search,
          decoration: DPField.decoration(
            hint: 'Search name, number or reference',
            prefix: const Icon(DPIcons.search, size: 20),
            suffix: _searchController.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(DPIcons.close),
                    onPressed: () {
                      setState(_searchController.clear);
                      _reload();
                    },
                  ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final f in _statusChips)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: DPChip(
                    label: f,
                    selected: _selectedFilter == f,
                    height: 36,
                    onTap: () => _setFilter(f),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final f in _typeChips)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: DPChip(
                          label: f
                              .replaceAll(' Purchase', '')
                              .replaceAll(' Credit', ''),
                          selected: _selectedFilter == f,
                          height: 36,
                          onTap: () =>
                              _setFilter(_selectedFilter == f ? 'All' : f),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            DPIconSquare(
              icon: DPIcons.calendar,
              size: 36,
              color: _range != null ? DP.green : DP.ink,
              semanticLabel: 'Filter by date',
              onTap: _selectDateRange,
            ),
          ],
        ),
        if (_range != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${fmt(_range!.start)} – ${fmt(_range!.end)}',
                  style: DP.caption,
                ),
              ),
              DPTextLink(
                label: 'Clear dates',
                onTap: () {
                  setState(() => _range = null);
                  _reload();
                },
              ),
            ],
          ),
        ],
      ],
    );
  }
}
