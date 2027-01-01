// lib/presentation/screens/admin/admin_dashboard_screen.dart
// Admin console home ("Control centre"): GET /api/admin/dashboard (stats,
// 7-day chart, recent transactions), what needs attention now, and the
// tools this staff role may use.
import 'package:flutter/material.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/async_view.dart';
import 'admin_models.dart';
import 'admin_widgets.dart';

class _Tool {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String route;
  final String permission;
  const _Tool(this.title, this.subtitle, this.icon, this.color, this.route,
      this.permission);
}

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String _period = 'Today';
  bool _chartUsers = false;

  /// Figures are per country (different currencies).
  String _country = 'NG';
  String _m(num v) => DP.moneyIn(v, str(_data['currency'], 'NGN'), decimals: false);
  Map<String, dynamic> _data = {};
  int _unreadAlerts = 0;
  Map<String, int> _badges = {};
  bool _loading = true;
  Object? _error;

  static const _periods = ['Today', 'This Week', 'This Month', 'This Year'];
  static const _periodValues = {
    'Today': 'today',
    'This Week': 'week',
    'This Month': 'month',
    'This Year': 'year',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = asMap(await api.get('/api/admin/dashboard',
          query: {'period': _periodValues[_period], 'country': _country}));
      int unread = _unreadAlerts;
      final badges = <String, int>{};
      if (adminCan('users:read')) {
        try {
          final k = asMap(await api.get('/api/admin/kyc/summary'));
          badges['/admin/kyc'] = toInt(k['accountsToApprove']) + toInt(k['upgradesToReview']);
        } catch (_) {}
      }
      if (adminCan('transactions:read')) {
        try {
          final b = asList(asMap(await api.get('/api/admin/funding/bank'))['topUps']);
          badges['/admin/bank-topups'] = b.where((t) => t['stage'] == 'sent').length;
        } catch (_) {}
      }
      badges['/admin/status'] = toInt(d['pending']);
      if (adminCan('alerts:read')) {
        try {
          unread = toInt(asMap(await api.get('/api/admin/alerts',
              query: {'limit': 1}))['unread']);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _data = d;
        _badges = badges;
        _unreadAlerts = unread;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e;
      });
    }
  }

  Future<void> _open(String route) async {
    await Navigator.pushNamed(context, route);
    if (mounted) _load();
  }

  String _change(dynamic v) {
    final n = toDouble(v);
    return '${n >= 0 ? '+' : ''}${n.toStringAsFixed(n % 1 == 0 ? 0 : 1)}%';
  }

  static const _tools = [
    _Tool('VTpass Portal', 'Transactions & commission', Icons.account_balance_rounded, Color(0xFF15368A), '/admin/vtpass/portal', 'commission:read'),
    _Tool('Ask Hawa', 'AI assistant for your data', Icons.auto_awesome, Color(0xFF7C3AED), '/admin/hawa', 'dashboard:read'),
    _Tool('KYC Review', 'Approve accounts & tier upgrades', Icons.verified_user_outlined, DP.green, '/admin/kyc', 'users:read'),
    _Tool('Manage Users', 'View, edit, fund, approve', Icons.group_outlined, DP.green, '/admin/users', 'users:read'),
    _Tool('Transactions', 'All payments & export', Icons.receipt_long_outlined, DP.navyIcon, '/admin/transactions', 'transactions:read'),
    _Tool('Bank Top-ups', 'Confirm customer transfers', Icons.account_balance_outlined, DP.green, '/admin/bank-topups', 'transactions:read'),
    _Tool('Status Update', 'Change transaction status', Icons.update_rounded, DP.navyIcon, '/admin/status', 'transactions:status'),
    _Tool('Refund System', 'Disputes & refunds', Icons.currency_exchange_rounded, DP.red, '/admin/refunds', 'disputes:manage'),
    _Tool('Fund Wallet', 'Credit a user wallet', Icons.account_balance_wallet_outlined, DP.green, '/admin/fund-wallet', 'wallet:fund'),
    _Tool('Self Fund', 'Top up admin wallet', Icons.attach_money_rounded, DP.amber, '/admin/self-fund', 'wallet:self-fund'),
    _Tool('Verify Payments', 'Check & credit transfers', Icons.verified_outlined, Color(0xFF0D9488), '/admin/verify', 'payments:verify'),
    _Tool('Send Notification', 'Message users', Icons.campaign_outlined, DP.navyIcon, '/admin/send-notification', 'notifications:send'),
    _Tool('Scheduled Notifications', 'Automatic daily messages', Icons.schedule_send_rounded, DP.green, '/admin/scheduled-notifications', 'notifications:send'),
    _Tool('Offers & Banners', 'Pop-up, offer lines, banners', Icons.campaign_rounded, Color(0xFFE8833A), '/admin/offers', 'settings:read'),
    _Tool('App version', 'Force old apps to update', Icons.system_update_rounded, DP.navy, '/admin/app-version', 'settings:read'),
    _Tool('Admin Alerts', 'Activity & warnings', Icons.notifications_active_outlined, DP.amber, '/admin/alerts', 'alerts:read'),
    _Tool('Admin Control', 'Roles & permissions', Icons.admin_panel_settings_outlined, DP.navyIcon, '/admin/control', 'roles:manage'),
    _Tool('Provider Settings', 'Bill provider & services', Icons.api_rounded, DP.amber, '/admin/vtpass', 'settings:read'),
    _Tool('Service Commission', 'Rates & revenue', Icons.trending_up_rounded, DP.green, '/admin/commission', 'commission:read'),
    _Tool('Transaction Limits', 'Caps & maintenance', Icons.speed_rounded, DP.amber, '/admin/limits', 'limits:read'),
    _Tool('Agents', 'Applications, sales & target bonuses', Icons.storefront_rounded, DP.green, '/admin/agents', 'users:read'),
    _Tool('Account Levels', 'Nigeria tier limits for new & verified users', Icons.stairs_outlined, DP.navyIcon, '/admin/ng-tiers', 'settings:read'),
    _Tool('Sierra Leone', 'Payment accounts & bonuses', Icons.flag_outlined, DP.green, '/admin/sl-funding', 'settings:read'),
    _Tool('Transfers & Cards', 'Cashwyre pricing', Icons.credit_card_rounded, DP.navyIcon, '/admin/cashwyre', 'settings:read'),
  ];

  List<_Tool> get _allowedTools =>
      _tools.where((t) => adminCan(t.permission)).toList();

  @override
  Widget build(BuildContext context) {
    final user = Session.instance.user;
    if (user == null || !user.isAdmin) {
      return AdminScaffold(
        title: 'Control centre',
        breadcrumb: 'Admin / Dashboard',
        body: const DPEmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Staff only',
          message: 'Your account doesn\'t have access to the admin console.',
        ),
      );
    }
    if (_loading) {
      return const AdminScaffold(
        title: 'Control centre',
        breadcrumb: 'Admin / Dashboard',
        body: DPLoading(),
      );
    }
    if (_error != null && _data.isEmpty) {
      return AdminScaffold(
        title: 'Control centre',
        breadcrumb: 'Admin / Dashboard',
        body: DPLoadError(error: _error, onRetry: _load),
      );
    }
    final revenue = toDouble(_data['revenue']);
    final txns = toInt(_data['transactions']);
    final pending = toInt(_data['pending']);
    final volume7d = asList(_data['volume7d']).map((d) => toDouble(d['value'])).toList();
    final users7d = asList(_data['users7d']).map((d) => toDouble(d['value'])).toList();
    final recent = asList(_data['recentTransactions']).map(AdminTxn.fromJson).toList();
    final periodWord = _period == 'Today' ? 'yesterday' : 'last ${_period.replaceFirst('This ', '').toLowerCase()}';
    return AdminScaffold(
      title: 'Control centre',
      breadcrumb: 'Admin / ${roleLabel(user.role)}',
      actions: [
        DPIconSquare(
          icon: DPIcons.bell,
          size: 40,
          color: DP.navyInk,
          background: Colors.transparent,
          semanticLabel: 'Admin alerts',
          onTap: () => _open('/admin/alerts'),
          badge: _unreadAlerts > 0
              ? Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: DP.red,
                    shape: BoxShape.circle,
                  ),
                )
              : null,
        ),
      ],
      body: RefreshIndicator(
        color: DP.green,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_greeting(), style: DP.caption),
                      const SizedBox(height: 2),
                      Text(dateLabel(DateTime.now()), style: DP.bodyStrong.copyWith(fontSize: 16)),
                    ],
                  ),
                ),
                _countrySwitch(),
              ],
            ),
            const SizedBox(height: 14),
            DPChipScroller(
              options: _periods,
              selected: _period,
              onSelect: (p) {
                setState(() => _period = p);
                _load();
              },
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.45,
              children: [
                _stat('Sales volume', _m(toDouble(_data['volume'])), '${_change(_data['volumeChange'])} vs $periodWord', hero: true),
                _stat('Transactions', '$txns', pending > 0 ? '$pending pending' : 'None pending', subColor: pending > 0 ? DP.amber : null),
                _stat('New users', '${toInt(_data['newUsers'])}', '${toInt(_data['totalUsers'])} in total'),
                _stat('Revenue', _m(revenue), '${_change(_data['revenueChange'])} vs $periodWord', subColor: toDouble(_data['revenueChange']) < 0 ? DP.red : DP.green),
              ],
            ),
            const SizedBox(height: 14),
            DPCard(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Last 7 days', style: DP.bodyStrong)),
                      _miniToggle('Volume', !_chartUsers, () => setState(() => _chartUsers = false)),
                      const SizedBox(width: 6),
                      _miniToggle('New users', _chartUsers, () => setState(() => _chartUsers = true)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _chartUsers
                      ? AdminBarChart(
                          values: users7d.isEmpty ? List.filled(7, 0.0) : users7d,
                          format: (v) => '${v.toInt()} new users',
                          color: DP.navyIcon,
                        )
                      : AdminBarChart(
                          values: volume7d.isEmpty ? List.filled(7, 0.0) : volume7d,
                          format: _m,
                          color: DP.blue,
                        ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _attention(),
            const SizedBox(height: 20),
            const DPSectionHeader('Tools'),
            _toolsGrid(),
            const SizedBox(height: 22),
            DPSectionHeader(
              'Recent transactions',
              actionLabel: 'See all',
              onAction: adminCan('transactions:read')
                  ? () => _open('/admin/transactions')
                  : null,
            ),
            if (recent.isEmpty)
              const DPCard(
                child: DPEmptyState(
                  icon: DPIcons.receipt,
                  title: 'No transactions yet',
                ),
              ),
            if (recent.isNotEmpty)
            AdminListCard(
              children: [
                for (final t in recent.take(8))
                  DPListRow(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    leading: DPIconBadge(
                      t.credit ? DPIcons.downLeft : DPIcons.upRight,
                      size: 40,
                      iconSize: 19,
                      color: t.credit ? DP.green : DP.navyIcon,
                      background: t.credit ? DP.mint : DP.blueTint,
                    ),
                    title: '${t.userName} · ${t.service}',
                    subtitle: '${adminAgo(t.minutesAgo)} · ${t.ref}',
                    trailing: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          t.money(t.amount),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: DP.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        StatusPill(t.status),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    final greet = h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
    return '$greet, ${Session.instance.user?.firstName ?? ''}';
  }

  /// NG / SL pill: figures are per country (different currencies).
  Widget _countrySwitch() {
    Widget seg(String code) {
      final on = _country == code;
      return Semantics(
        button: true,
        selected: on,
        label: code == 'NG' ? 'Nigeria' : 'Sierra Leone',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () {
            if (on) return;
            setState(() => _country = code);
            _load();
          },
          child: AnimatedContainer(
            duration: DPMotion.fast,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 36),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: on ? DP.blue : Colors.transparent,
              borderRadius: BorderRadius.circular(DP.rPill),
            ),
            child: Text(code, style: TextStyle(color: on ? Colors.white : DP.inkSoft, fontSize: 12.5, fontWeight: FontWeight.w800)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: DP.surface,
        borderRadius: BorderRadius.circular(DP.rPill),
        border: Border.all(color: DP.border),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [seg('NG'), seg('SL')]),
    );
  }

  Widget _stat(String label, String value, String sub, {bool hero = false, Color? subColor}) {
    final fg = hero ? Colors.white : DP.ink;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: hero ? DP.heroGradient : null,
        color: hero ? null : DP.surface,
        borderRadius: BorderRadius.circular(DP.rXl),
        border: hero ? null : Border.all(color: DP.border),
        boxShadow: hero ? DP.glow(DP.navy, strength: 0.5) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: hero ? const Color(0xFFCFE0FF) : DP.muted, fontSize: 12)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(color: fg, fontSize: 22, fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()])),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: hero ? const Color(0xFF7CF0C1) : (subColor ?? DP.muted), fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _miniToggle(String label, bool on, VoidCallback onTap) => Semantics(
        button: true,
        selected: on,
        child: Material(
          color: on ? DP.blueTint : Colors.transparent,
          borderRadius: BorderRadius.circular(DP.rPill),
          child: InkWell(
            borderRadius: BorderRadius.circular(DP.rPill),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(label, style: TextStyle(color: on ? DP.navyInk : DP.muted, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      );

  /// What needs a person now, most urgent first; only items with work.
  Widget _attention() {
    final kyc = _badges['/admin/kyc'] ?? 0;
    final topUps = _badges['/admin/bank-topups'] ?? 0;
    final pending = toInt(_data['pending']);
    final rows = <(Color, String, String, String, String?)>[
      if (_unreadAlerts > 0)
        (DP.red, '$_unreadAlerts unread alert${_unreadAlerts == 1 ? '' : 's'}', 'Sign-ins, failed PINs and provider problems', 'Review', adminCan('alerts:read') ? '/admin/alerts' : null),
      if (topUps > 0)
        (DP.red, '$topUps bank top-up${topUps == 1 ? '' : 's'} to confirm', 'Customers are waiting for their money', 'Confirm', adminCan('transactions:read') ? '/admin/bank-topups' : null),
      if (pending > 0)
        (DP.amber, '$pending pending transaction${pending == 1 ? '' : 's'}', 'Check with the provider or update the status', 'Open', adminCan('transactions:status') ? '/admin/status' : null),
      if (kyc > 0)
        (DP.amber, '$kyc account${kyc == 1 ? '' : 's'} to approve', 'New accounts and limit upgrades', 'Approve', adminCan('users:read') ? '/admin/kyc' : null),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Needs your attention', style: DP.section)),
            if (rows.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: DP.redBg, borderRadius: BorderRadius.circular(DP.rPill)),
                child: Text('${rows.length}', style: const TextStyle(color: DP.red, fontSize: 12, fontWeight: FontWeight.w800)),
              ),
          ],
        ),
        const SizedBox(height: 10),
        AdminListCard(
          children: rows.isEmpty
              ? [
                  DPListRow(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    leading: DPIconBadge(DPIcons.checkCircle, size: 36, iconSize: 18, color: DP.green, background: DP.mint),
                    title: 'All clear',
                    subtitle: 'Nothing is waiting for you right now.',
                  ),
                ]
              : [
                  for (final r in rows)
                    DPListRow(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      onTap: r.$5 == null ? null : () => _open(r.$5!),
                      leading: Container(width: 10, height: 10, decoration: BoxDecoration(color: r.$1, shape: BoxShape.circle)),
                      title: r.$2,
                      subtitle: r.$3,
                      trailing: r.$5 == null
                          ? null
                          : Text(r.$4, style: TextStyle(color: DP.navyInk, fontSize: 13, fontWeight: FontWeight.w700, decoration: TextDecoration.underline)),
                    ),
                ],
        ),
      ],
    );
  }

  /// Round-cornered icon tiles, 4 to a row on a phone.
  Widget _toolsGrid() {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 900 ? 8 : (c.maxWidth >= 560 ? 6 : 4);
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _allowedTools.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: 14,
          crossAxisSpacing: 8,
          mainAxisExtent: 96,
        ),
        itemBuilder: (_, i) {
          final t = _allowedTools[i];
          final count = _badges[t.route] ?? 0;
          return DPAppear(
            delay: DPMotion.stagger(i, stepMs: 30),
            child: Semantics(
              button: true,
              label: '${t.title}. ${t.subtitle}${count > 0 ? '. $count waiting' : ''}',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(DP.rLg),
                onTap: () => _open(t.route),
                child: Column(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: t.color.withValues(alpha: DP.isDark ? 0.22 : 0.12),
                            borderRadius: BorderRadius.circular(17),
                            border: Border.all(color: t.color.withValues(alpha: 0.22)),
                          ),
                          child: Icon(t.icon, size: 24, color: DP.isDark ? Color.lerp(t.color, Colors.white, 0.45) : t.color),
                        ),
                        if (count > 0)
                          Positioned(
                            right: -6,
                            top: -6,
                            child: Container(
                              constraints: const BoxConstraints(minWidth: 20),
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(color: DP.red, borderRadius: BorderRadius.circular(DP.rPill), border: Border.all(color: DP.surface, width: 2)),
                              child: Text('$count', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      t.title,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: DP.caption.copyWith(color: DP.inkSoft, fontSize: 11, fontWeight: FontWeight.w600, height: 1.2),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    });
  }
}
