// lib/presentation/screens/dashboard/dashboard_screen.dart
// Home: balance card, essential services, promo banners, recent
// transactions (GET /api/me/home), Services tab and bottom menu.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../core/format.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../ui/ui.dart';
import '../../widgets/photo_banner.dart';
import '../../widgets/wallet_stack_card.dart';
import '../../widgets/transaction_widgets.dart';
import '../bills/pay_bills_screen.dart';
import '../sierra_leone/sl_welcome_popup.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
  bool _isBalanceVisible = true;
  List<Map<String, dynamic>> _recent = [];
  bool _loading = true;
  String? _loadError;
  String? _maintenance;

  @override
  void initState() {
    super.initState();
    _load();
    // Sierra Leone accounts open in the dark "E2" look (unless the person
    // picked a theme in Settings); Nigeria stays light.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ThemeController.instance.accountDefault(dark: _sl);
    });
    // Sierra Leone: the "Kushe!" welcome pop-up, once after logging in.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !_sl || !Session.instance.welcomePending) return;
      Session.instance.welcomePending = false;
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      final go = await showSlWelcome(context, firstName: Session.instance.user?.firstName ?? '');
      if (go == true && mounted) {
        _showServiceGroup('Pay Bill', 'EDSA, airtime, data and international airtime', _billGroup);
      }
    });
  }

  Future<void> _load() async {
    try {
      final data = asMap(await api.get('/api/me/home'));
      final u = data['user'];
      if (u is Map) Session.instance.setUser(u.cast<String, dynamic>());
      Session.instance.unread.value = toInt(data['unreadNotifications']);
      if (!mounted) return;
      setState(() {
        _recent = asList(data['recentTransactions']);
        _maintenance = data['maintenance']?.toString();
        _loading = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = errorMessage(e);
      });
    }
  }

  /// Opens a page and refreshes the home data when it closes.
  Future<Object?> _go(String route, {Object? arguments}) async {
    final r = await Navigator.pushNamed(context, route, arguments: arguments);
    if (mounted) _load();
    return r;
  }

  bool get _sl => Session.instance.isSierraLeone;

  static const List<DPService> _slBillGroup = [
    DPService('EDSA', DPIcons.bolt, '/sl/electricity', DPAssets.svcElectricity, DP.green),
    DPService('Airtime', DPIcons.smartphone, '/sl/airtime', DPAssets.svcAirtime, DP.navyIcon),
    DPService('Data', DPIcons.wifi, '/sl/data', DPAssets.svcData, DP.navyIcon),
    DPService('International', DPIcons.globe, '/international-airtime', DPAssets.svcInternational, DP.navyIcon),
  ];
  static const List<DPService> _slTvGroup = [
    DPService('DSTV', DPIcons.tv, '/sl/cable', DPAssets.dstv, DP.navyIcon),
    DPService('GOtv', DPIcons.tv, '/sl/cable', DPAssets.gotv, DP.green),
    DPService('StarTimes', DPIcons.tv, '/sl/cable', DPAssets.startimes, DP.amber),
  ];

  List<DPService> get _billGroup => _sl ? _slBillGroup : _payBillGroup;
  List<DPService> get _tvGroup => _sl ? _slTvGroup : _payTvGroup;

  static const List<DPService> _payBillGroup = [
    DPService('Electricity', DPIcons.bolt, '/electricity', DPAssets.svcElectricity, DP.green),
    DPService('Airtime', DPIcons.smartphone, '/airtime', DPAssets.svcAirtime, DP.navyIcon),
    DPService('Data', DPIcons.wifi, '/data', DPAssets.svcData, DP.navyIcon),
  ];
  static const List<DPService> _payTvGroup = [
    DPService('DSTV', DPIcons.tv, '/cable', DPAssets.dstv, DP.navyIcon),
    DPService('GOtv', DPIcons.tv, '/cable', DPAssets.gotv, DP.green),
    DPService('StarTimes', DPIcons.tv, '/cable', DPAssets.startimes, DP.amber),
  ];

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  // ==================== NAVIGATION ====================

  void _openServiceRoute(String route) {
    HapticFeedback.lightImpact();
    switch (route) {
      case '/services':
        _onNavTap(2);
        return;
      case '/bills':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BillsScreen(
              onSelect: (r) {
                Navigator.pop(context);
                _openServiceRoute(r);
              },
            ),
          ),
        );
        return;
      case '/wallet:add':
        _go('/wallet');
        return;
      case '/wallet:send':
        _go('/send-money');
        return;
      default:
        _go(route);
    }
  }

  /// Transactions and Profile are pushed pages with their own bottom menu.
  /// When they close they say which tab to show next.
  Future<void> _pushTab(String route) async {
    final result = await _go(route);
    if (!mounted) return;
    switch (result) {
      case 'transactions':
        _onNavTap(1);
        break;
      case 'services':
        setState(() => _selectedIndex = 2);
        break;
      case 'profile':
        _onNavTap(3);
        break;
      case 'send':
        _go('/send-money');
        setState(() => _selectedIndex = 0);
        break;
      default:
        setState(() => _selectedIndex = 0);
    }
  }

  void _onNavTap(int i) {
    HapticFeedback.lightImpact();
    switch (i) {
      case 0:
      case 2:
        if (_selectedIndex != i) setState(() => _selectedIndex = i);
        break;
      case 1:
        setState(() => _selectedIndex = 1);
        _pushTab('/transactions');
        break;
      case 3:
        setState(() => _selectedIndex = 3);
        _pushTab('/settings');
        break;
    }
  }

  void _showServiceGroup(String title, String subtitle, List<DPService> group) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: DP.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DP.rXl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DPSheetHandle(),
              const SizedBox(height: 8),
              Text(title, style: DP.title),
              const SizedBox(height: 4),
              Text(subtitle, style: DP.caption),
              const SizedBox(height: 18),
              DPServiceGrid(
                columns: 3,
                tiles: [
                  for (final s in group)
                    DPServiceTile(
                      icon: s.icon,
                      label: s.name,
                      image: s.image,
                      color: s.color,
                      onTap: () {
                        Navigator.pop(ctx);
                        _openServiceRoute(s.route);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== SECTIONS ====================

  /// App bar: menu avatar · centred logo · notifications, then the greeting.
  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Semantics(
                    button: true,
                    label: 'Open menu',
                    child: GestureDetector(
                      onTap: () => _scaffoldKey.currentState?.openDrawer(),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: DP.blueTint,
                        ),
                        child: ClipOval(
                          child: DPAvatar(
                              name: Session.instance.user?.fullName ?? '',
                              bytes: Session.instance.user?.avatarBytes,
                              size: 44),
                        ),
                      ),
                    ),
                  ),
                ),
                // Centre logo (white letters in dark mode).
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: const DPWordmark(height: 30),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: DPIconSquare(
                    icon: DPIcons.bell,
                    size: 44,
                    color: DP.navyInk,
                    background: Colors.transparent,
                    semanticLabel: 'Notifications',
                    onTap: () => _go('/notifications'),
                    badge: Session.instance.unread.value > 0
                        ? Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: DP.red,
                              shape: BoxShape.circle,
                              border: Border.all(color: DP.surface, width: 1.5),
                            ),
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Hello, ${Session.instance.user?.firstName ?? 'there'}!',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: DP.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(_greeting(), style: DP.caption.copyWith(fontSize: 13)),
        ],
      ),
    );
  }


  // ── Promo banners (photo banners, premium) ─────────────────────────
  static const _navy = [Color(0xFF071A33), Color(0xFF143E7A)];
  static const _emerald = [Color(0xFF032A1F), Color(0xFF07734F)];
  static const _plum = [Color(0xFF2A0A2E), Color(0xFF7A1F6E)];
  static const _ember = [Color(0xFF2B1204), Color(0xFFB4530F)];

  Widget _tvBanner(String route, String subtitle) => PhotoBanner(
        key: const ValueKey('banner-tv'),
        tag: 'Cable TV',
        title: 'Never miss\nyour shows',
        subtitle: subtitle,
        cta: 'Renew now',
        photo: 'assets/images/banner_tv.jpg',
        photoAlignment: const Alignment(0.3, 0),
        colors: _navy,
        accent: const Color(0xFF5CC8FF),
        chip: 'Instant',
        chipIcon: Icons.play_arrow_rounded,
        onTap: () => _openServiceRoute(route),
      );

  Widget _intlBanner(String subtitle) => PhotoBanner(
        key: const ValueKey('banner-intl'),
        tag: 'International airtime',
        title: 'Call home,\nwherever home is',
        subtitle: subtitle,
        cta: 'Top up abroad',
        photo: 'assets/images/banner_call.jpg',
        photoAlignment: const Alignment(0, -0.45),
        colors: _emerald,
        accent: const Color(0xFF6EE7B7),
        chip: '150+ countries',
        chipIcon: Icons.public_rounded,
        onTap: () => _openServiceRoute('/international-airtime'),
      );

  List<Widget> _slBanners() => [
        PhotoBanner(
          key: const ValueKey('banner-momo'),
          tag: 'Add money',
          title: 'Top up in\nseconds',
          subtitle: 'Dial a code, approve with your PIN. Done.',
          cta: 'Add money',
          mobileMoney: true,
          colors: _ember,
          accent: const Color(0xFFFFB25B),
          onTap: () => _go('/wallet'),
        ),
        _tvBanner('/sl/cable', 'DStv, GOtv & StarTimes, paid in Leones.'),
        _intlBanner('Send airtime to family in Nigeria, Ghana, the UK and more.'),
        PhotoBanner(
          key: const ValueKey('banner-withdraw'),
          tag: 'Withdraw',
          title: 'Cash out\nin a minute',
          subtitle: 'Straight to your Orange Money or Afrimoney.',
          cta: 'Withdraw',
          photo: 'assets/images/banner_wow.jpg',
          photoAlignment: const Alignment(0, -0.5),
          colors: _plum,
          accent: const Color(0xFFF0ABFC),
          chip: 'Instant',
          chipIcon: Icons.bolt_rounded,
          onTap: () => _go('/sl/withdraw'),
        ),
      ];

  List<Widget> _ngBanners() => [
        _intlBanner('Top up loved ones\' phones abroad in seconds.'),
        _tvBanner('/cable', 'DStv, GOtv & StarTimes, renewed instantly.'),
        PhotoBanner(
          key: const ValueKey('banner-earn'),
          tag: 'Rewards',
          title: 'Wow! Earn on\nevery bill',
          subtitle: 'Earn commission each time you buy airtime, data, TV or electricity.',
          cta: 'See earnings',
          photo: 'assets/images/banner_wow.jpg',
          photoAlignment: const Alignment(0, -0.5),
          colors: _plum,
          accent: const Color(0xFFF0ABFC),
          chip: 'Earnings',
          chipIcon: Icons.auto_awesome_rounded,
          onTap: () => _go('/commission'),
        ),
        PhotoBanner(
          key: const ValueKey('banner-refer'),
          tag: 'Refer & earn',
          title: 'Invite friends,\nboth earn ₦200',
          subtitle: 'Share your code. You both get ₦200 when they start paying.',
          cta: 'Invite now',
          photo: 'assets/images/banner_call.jpg',
          photoAlignment: const Alignment(0, -0.45),
          colors: _ember,
          accent: const Color(0xFFFFB25B),
          chip: '₦200 each',
          chipIcon: Icons.card_giftcard_rounded,
          onTap: () => _go('/referral'),
        ),
      ];

  Widget _buildBalanceCard() {
    final user = Session.instance.user;
    // Sierra Leone: the new wallet card (Earnings card behind, actions
    // hanging off the bottom). Nigeria keeps the current card for now.
    if (_sl) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: DPLayout.gutter(context)),
        child: WalletStackCard(
          neon: true, // same E2 card in light and dark mode
          balance: user?.balance ?? 0,
          earnings: user?.commissionBalance ?? 0,
          visible: _isBalanceVisible,
          onToggleVisible: () => setState(() => _isBalanceVisible = !_isBalanceVisible),
          onEarnings: () => _go('/commission'),
          onHistory: () => _onNavTap(1),
          pills: [
            WalletPill('Add Money', const Color(0xFF10B981), () => _go('/wallet')),
            WalletPill('Withdraw', const Color(0xFF3B82F6), () => _go('/sl/withdraw')),
            WalletPill('Send', const Color(0xFF8B5CF6), () => _go('/send-money')),
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: DPLayout.gutter(context)),
      child: DPBalanceCard(
        balance: user?.balance ?? 0,
        earnings: user?.commissionBalance ?? 0,
        visible: _isBalanceVisible,
        onToggleVisible: () =>
            setState(() => _isBalanceVisible = !_isBalanceVisible),
        onEarnings: () => _go('/commission'),
        actions: [
          DPQuickAction(DPIcons.plus, 'Add Money', () => _go('/wallet')),
          DPQuickAction(DPIcons.upRight, 'Send', () => _go('/send-money')),
          // Sierra Leone: Withdraw to your own Orange Money / Afrimoney.
          if (_sl)
            DPQuickAction(DPIcons.downLeft, 'Withdraw', () => _go('/sl/withdraw'))
          else
            DPQuickAction(
              DPIcons.receipt,
              'Pay Bills',
              () => _showServiceGroup('Pay Bill', 'Electricity, airtime and data', _billGroup),
            ),
          DPQuickAction(DPIcons.history, 'History', () => _onNavTap(1)),
        ],
      ),
    );
  }

  Widget _buildServicesGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DPSectionHeader(
            'Essential Services',
            actionLabel: 'More',
            onAction: () => _onNavTap(2),
          ),
          DPServiceGrid(
            columns: 3,
            tiles: [
              DPServiceTile(
                icon: DPIcons.receipt,
                label: 'Pay Bill',
                image: DPAssets.svcBills,
                color: DP.green,
                onTap: () => _showServiceGroup(
                  'Pay Bill',
                  _sl ? 'EDSA, airtime, data and international airtime' : 'Electricity, airtime and data',
                  _billGroup,
                ),
              ),
              DPServiceTile(
                icon: DPIcons.tv,
                label: 'Pay TV',
                image: DPAssets.svcTv,
                color: DP.navyIcon,
                onTap: () => _showServiceGroup(
                  'Pay TV',
                  'DSTV, GOtv and StarTimes',
                  _tvGroup,
                ),
              ),
              if (_sl)
                DPServiceTile(
                  icon: DPIcons.bolt,
                  label: 'EDSA Electricity',
                  image: DPAssets.svcElectricity,
                  color: DP.green,
                  onTap: () => _openServiceRoute('/sl/electricity'),
                )
              else
                DPServiceTile(
                  icon: DPIcons.globe,
                  label: 'International Airtime',
                  image: DPAssets.svcInternational,
                  color: DP.navyIcon,
                  onTap: () => _openServiceRoute('/international-airtime'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Bank / mobile money transfers (other countries too) and dollar cards.
  /// Sierra Leone accounts only.
  Widget _buildGlobalServices() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DPSectionHeader('Send & Spend Globally'),
          DPServiceGrid(
            columns: 3,
            tiles: [
              DPServiceTile(
                icon: DPIcons.bank,
                label: 'Bank & Mobile Money',
                color: DP.navyIcon,
                onTap: () => _openServiceRoute('/payout'),
              ),
              DPServiceTile(
                icon: DPIcons.card,
                label: 'Dollar Card',
                color: DP.green,
                onTap: () => _openServiceRoute('/cards'),
              ),
              DPServiceTile(
                icon: DPIcons.globe,
                label: 'International Airtime',
                image: DPAssets.svcInternational,
                color: DP.navyIcon,
                onTap: () => _openServiceRoute('/international-airtime'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNotices() {
    final user = Session.instance.user;
    final notices = <Widget>[
      if (_maintenance != null && _maintenance!.isNotEmpty)
        DPBanner(_maintenance!, tone: DPTone.warning, icon: DPIcons.info),
      if (user != null && !user.isApproved)
        GestureDetector(
          onTap: _sl ? () => _go('/sl/tiers') : null,
          child: DPBanner(
            user.approvalNote != null
                ? 'Your account was not approved: ${user.approvalNote}. Contact support if you think this is a mistake.'
                : 'Your account is waiting for approval. You can look around, but payments are paused until it\'s approved.',
            tone: user.approvalNote != null ? DPTone.error : DPTone.warning,
            icon: DPIcons.info,
          ),
        ),
      // Sierra Leone: account level and how to raise the limits.
      if (user != null && _sl && user.isApproved && user.tier > 0 && user.tier < 4)
        DPCard(
          onTap: () => _go('/sl/tiers'),
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              const DPIconBadge(DPIcons.shieldCheck, size: 38, iconSize: 19),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tier ${user.tier} account', style: DP.bodyStrong),
                    Text('Upgrade for higher daily limits and balance', style: DP.caption),
                  ],
                ),
              ),
              Icon(DPIcons.chevronRight, color: DP.muted),
            ],
          ),
        ),
      if (user != null && !user.pinSet)
        GestureDetector(
          onTap: () => _go('/pin-setup'),
          child: const DPBanner(
            'Create your payment PIN to start paying. Tap here.',
            tone: DPTone.info,
            icon: DPIcons.lock,
          ),
        ),
    ];
    if (notices.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        children: [
          for (final n in notices) ...[n, const SizedBox(height: 8)],
        ],
      ),
    );
  }

  Widget _buildRecentTransactions() {
    final list = _recent.take(5).toList();
    Widget content;
    if (_loading) {
      content = const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            DPSkeleton(height: 44),
            SizedBox(height: 12),
            DPSkeleton(height: 44),
          ],
        ),
      );
    } else if (_loadError != null && list.isEmpty) {
      content = DPEmptyState(
        icon: DPIcons.alert,
        title: 'Couldn\'t load your activity',
        message: _loadError,
        actionLabel: 'Try again',
        onAction: _load,
      );
    } else if (list.isEmpty) {
      content = DPEmptyState(
        icon: DPIcons.receipt,
        title: 'No transactions yet',
        message: 'Add money to your wallet to start paying bills.',
        actionLabel: 'Add Money',
        animated: true,
        onAction: () => _go('/wallet'),
      );
    } else {
      content = Column(
        children: [
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0) Divider(height: 1, color: DP.borderSoft),
            TransactionRow(tx: list[i]),
          ],
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DPSectionHeader(
            'Transaction History',
            actionLabel: 'See All',
            onAction: () => _onNavTap(1),
          ),
          DPCard(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: content,
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    final user = Session.instance.user;
    final items = <(IconData, String, String?)>[
      (Icons.apps_rounded, 'All Services', null),
      if (user?.isAdmin ?? false)
        (Icons.admin_panel_settings_outlined, 'Admin Console', '/admin'),
      (DPIcons.shieldCheck, 'Transaction Validation', '/transaction-validation'),
      (Icons.gavel_rounded, 'My Disputes', '/user-disputes'),
      (DPIcons.referral, 'Refer & Earn', '/referral'),
      // BVN/NIN checks are Nigerian.
      if (!_sl) (DPIcons.badge, 'Verify Identity (KYC)', '/kyc'),
      (DPIcons.settings, 'App Settings', '/settings'),
      (DPIcons.help, 'Help & Support', '/help'),
    ];
    return Drawer(
      backgroundColor: DP.surface,
      width: 280,
      shape: const RoundedRectangleBorder(),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
            color: DP.navy,
            child: Row(
              children: [
                DPAvatar(name: user?.fullName ?? '', size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xB3FFFFFF),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 12),
              children: [
                for (var i = 0; i < items.length; i++)
                  _drawerTile(
                    items[i].$1,
                    items[i].$2,
                    selected: i == 0,
                    onTap: () {
                      Navigator.pop(context);
                      final route = items[i].$3;
                      if (route == null) {
                        _onNavTap(2);
                      } else if (route == '/settings') {
                        _onNavTap(3);
                      } else {
                        _go(route);
                      }
                    },
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Divider(color: DP.border),
                ),
                _drawerTile(
                  DPIcons.logout,
                  'Logout',
                  color: DP.red,
                  onTap: () async {
                    await Session.instance.logout();
                    if (!context.mounted) return;
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/login',
                      (_) => false,
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(16),
            child: Text('Version 1.0.0', style: DP.caption),
          ),
        ],
      ),
    );
  }

  Widget _drawerTile(
    IconData icon,
    String title, {
    bool selected = false,
    Color? color,
    required VoidCallback onTap,
  }) {
    final c = color ?? (selected ? DP.navyInk : DP.inkSoft);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected ? DP.blueTint : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: selected
              ? BorderSide(color: DP.navyInk, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(icon, color: c, size: 21),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: c,
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Session.instance, Session.instance.unread]),
      builder: (context, _) => _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    // Sierra Leone accounts get the new E1 look across the app first.
    DPStyle.e1 = _sl;
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _sl ? (DP.isDark ? const Color(0xFF03060F) : const Color(0xFFF2F5FB)) : DP.bg,
      drawer: _buildDrawer(),
      body: Stack(
        children: [
          // E2: shifting colour and a giant floating logo behind everything.
          if (_sl) Positioned.fill(child: E2Backdrop(light: !DP.isDark)),
          SafeArea(
        bottom: false,
        child: PopScope(
          canPop: _selectedIndex != 2,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _selectedIndex == 2) {
              setState(() => _selectedIndex = 0);
            }
          },
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, a) =>
                FadeTransition(opacity: a, child: child),
            child: _selectedIndex == 2
                ? ServicesView(
                    key: const ValueKey('services'),
                    recentTransactions: _recent,
                    onSelect: _openServiceRoute,
                  )
                : Column(
                    key: const ValueKey('home'),
                    children: [
                      _buildAppBar(),
                      Expanded(
                        child: RefreshIndicator(
                          color: DP.green,
                          onRefresh: _load,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(top: 6, bottom: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                DPAppear(
                                  scaleFrom: 0.97,
                                  child: _buildBalanceCard(),
                                ),
                                const SizedBox(height: 20),
                                _buildNotices(),
                                DPAppear(
                                  delay: const Duration(milliseconds: 120),
                                  child: _buildServicesGrid(),
                                ),
                                // Sierra Leone accounts only (Cashwyre).
                                if (_sl) ...[
                                  const SizedBox(height: 20),
                                  DPAppear(
                                    delay: const Duration(milliseconds: 190),
                                    child: _buildGlobalServices(),
                                  ),
                                ],
                                const SizedBox(height: 20),
                                DPAppear(
                                  delay: const Duration(milliseconds: 260),
                                  child: _HomeBanners(banners: _sl ? _slBanners() : _ngBanners()),
                                ),
                                const SizedBox(height: 20),
                                DPAppear(
                                  delay: const Duration(milliseconds: 360),
                                  child: _buildRecentTransactions(),
                                ),
                              ],
                            ),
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
      bottomNavigationBar: DPBottomNav(
        index: _selectedIndex,
        items: kDPTabs,
        onTap: _onNavTap,
        onCenter: () => _go('/send-money'),
      ),
    );
  }
}

/// Auto-sliding promo banners with page dots.
class _HomeBanners extends StatefulWidget {
  final List<Widget> banners;
  const _HomeBanners({required this.banners});

  @override
  State<_HomeBanners> createState() => _HomeBannersState();
}

class _HomeBannersState extends State<_HomeBanners> {
  final PageController _page = PageController(viewportFraction: 0.9);
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_page.hasClients || widget.banners.length < 2) return;
      final next = (_index + 1) % widget.banners.length;
      _page.animateToPage(
        next,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 186,
          child: PageView.builder(
            controller: _page,
            itemCount: widget.banners.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(6, 2, 6, 12),
                child: widget.banners[i],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.banners.length, (i) {
            final on = i == _index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: on ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: on ? DP.green : DP.border,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}
