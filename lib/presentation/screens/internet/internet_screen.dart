// lib/presentation/screens/internet/internet_screen.dart
// Network, phone, plan (GET /api/services/data/plans) → review →
// POST /api/services/data.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api.dart';
import '../../../core/api/catalog.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/async_view.dart';
import '../../widgets/offers.dart';
import '../../widgets/payment_flow.dart';
import '../../widgets/phone_network_card.dart';

class InternetScreen extends StatefulWidget {
  const InternetScreen({super.key});

  @override
  State<InternetScreen> createState() => _InternetScreenState();
}

class _InternetScreenState extends State<InternetScreen> {
  final _phoneController = TextEditingController();
  String? _selectedNetwork = 'MTN';
  Plan? _selectedPlan;
  String _planFilter = 'Best offers';

  Map<String, String> _networkIds = const {
    'MTN': 'mtn',
    'Airtel': 'airtel',
    'Glo': 'glo',
    '9mobile': '9mobile',
  };
  List<Map<String, String>> _recent = [];
  List<Plan> _plans = [];
  bool _plansLoading = false;
  Object? _plansError;

  @override
  void initState() {
    super.initState();
    _loadLookups();
    _loadPlans();
  }

  Future<void> _loadLookups() async {
    try {
      final nets = await Catalog.networks();
      if (nets.isNotEmpty && mounted) {
        setState(() => _networkIds = {
              for (final n in nets) str(n['name']): str(n['id']),
            });
      }
    } catch (_) {}
    final recent = await Catalog.recentRecipients('data');
    if (!mounted) return;
    setState(() => _recent = [
          for (final t in recent)
            {
              'phone': str(t['recipient']),
              'network': str(asMap(t['metadata'])['network']),
            },
        ]);
  }

  Future<void> _loadPlans() async {
    final network = _selectedNetwork;
    if (network == null) return;
    setState(() {
      _plansLoading = true;
      _plansError = null;
      _plans = [];
    });
    try {
      final r = await api.get('/api/services/data/plans',
          query: {'network': _networkIds[network] ?? network.toLowerCase()});
      if (!mounted || network != _selectedNetwork) return;
      setState(() {
        _plans = Plan.listFrom(r);
        _plansLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _plansLoading = false;
        _plansError = e;
      });
    }
  }

  void _selectNetwork(String? name) {
    if (name == null || name == _selectedNetwork) return;
    setState(() {
      _selectedNetwork = name;
      _selectedPlan = null;
    });
    _loadPlans();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  int _days(Plan p) {
    final v = (p.validity ?? '').toLowerCase();
    final n = int.tryParse(v.split(' ').first) ?? 30;
    if (v.contains('week')) return n * 7;
    if (v.contains('month')) return n * 30;
    return n;
  }

  bool _matches(Plan p) {
    final d = _days(p);
    switch (_planFilter) {
      case 'Daily':
        return d <= 3;
      case 'Weekly':
        return d > 3 && d <= 14;
      case 'Monthly':
        return d > 14;
    }
    return true;
  }

  static final _sizeRe = RegExp(r'(\d+(?:\.\d+)?)\s*(TB|GB|MB)', caseSensitive: false);

  /// "1.5GB" from the plan name, or null.
  String? _size(Plan p) {
    final m = _sizeRe.firstMatch(p.name);
    return m == null ? null : '${m.group(1)}${m.group(2)!.toUpperCase()}';
  }

  /// Megabytes in the plan, for "best value".
  double _mb(Plan p) {
    final m = _sizeRe.firstMatch(p.name);
    if (m == null) return 0;
    final n = double.tryParse(m.group(1)!) ?? 0;
    final u = m.group(2)!.toUpperCase();
    return u == 'TB' ? n * 1024 * 1024 : u == 'GB' ? n * 1024 : n;
  }

  /// Cheapest per GB among plans of at least 1GB lasting 7 days or more.
  Plan? get _bestValue {
    final c = _plans.where((p) => _mb(p) >= 1024 && _days(p) >= 7 && p.price > 0).toList()
      ..sort((a, b) => (a.price / _mb(a)).compareTo(b.price / _mb(b)));
    return c.isEmpty ? null : c.first;
  }

  /// "Best offers": a short mix, cheapest per MB first.
  List<Plan> get _bestOffers {
    final c = _plans.where((p) => _mb(p) > 0 && p.price > 0).toList()
      ..sort((a, b) => (a.price / _mb(a)).compareTo(b.price / _mb(b)));
    final picked = c.take(6).toList()..sort((a, b) => a.price.compareTo(b.price));
    return picked.isEmpty ? _plans.take(6).toList() : picked;
  }

  void _openReview() {
    final phone = _phoneController.text.trim();
    if (_selectedNetwork == null || _selectedPlan == null) {
      dpSnack(context, 'Choose a network and a plan', error: true);
      return;
    }
    if (phone.length != 11) {
      dpSnack(context, 'Enter an 11-digit phone number', error: true);
      return;
    }
    final plan = _selectedPlan!;
    final network = _selectedNetwork!;
    showReviewAndPay(
      context,
      icon: DPIcons.wifi,
      title: '$network ${plan.name} data',
      serviceLabel: '$network Data',
      amount: plan.price,
      service: 'data',
      rows: [
        DPReviewRow('Phone number', phone),
        DPReviewRow('Network', '$network Nigeria'),
        DPReviewRow('Plan', '${plan.name}${plan.validity != null ? ' · ${plan.validity}' : ''}'),
        const DPReviewRow('Service fee', '₦0.00'),
        DPReviewRow('Total to pay', DP.naira(plan.price), strong: true),
      ],
      footnote: 'Data activates on the number above and can\'t be moved.',
      onPay: (pin) async {
        final r = await api.post('/api/services/data', {
          'network': _networkIds[network] ?? network.toLowerCase(),
          'phone': phone,
          'planCode': plan.code,
          'pin': pin,
        });
        return asMap(asMap(r)['transaction']);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final phone = _phoneController.text.trim();
    final best = _bestValue;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            DPTopBar(
              title: 'Data',
              actionLabel: 'History',
              onAction: () => Navigator.pushNamed(context, '/transactions'),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const OfferStrip('data'),
                    PhoneNetworkCard(
                      controller: _phoneController,
                      network: _selectedNetwork,
                      networks: _networkIds.keys.toList(),
                      note: _selectedNetwork != null && phone.length >= 4 ? '$_selectedNetwork Nigeria' : null,
                      onNetwork: _selectNetwork,
                      onChanged: (v) {
                        final g = guessNigerianNetwork(v);
                        if (g != null && _networkIds.containsKey(g)) _selectNetwork(g);
                        setState(() {});
                      },
                    ),
                    RecentNumbers(
                      recent: _recent,
                      current: phone,
                      onPick: (c) {
                        setState(() => _phoneController.text = c['phone']!);
                        if (_networkIds.containsKey(c['network'])) _selectNetwork(c['network']);
                      },
                    ),
                    if (best != null && !_plansLoading) ...[
                      const SizedBox(height: 12),
                      _bestValueCard(best),
                    ],
                    _buildPlanSection(),
                    if (_selectedPlan != null) ...[
                      const SizedBox(height: 12),
                      WalletCommissionCard(amount: _selectedPlan!.price, service: 'data'),
                    ],
                    const PromoBanners('data', margin: EdgeInsets.only(top: 14)),
                    const OfferSection('More for you'),
                    const MoreForYou([
                      MoreItem('Airtime', 'Instant top-up', DPIcons.phone, DP.navy, '/airtime'),
                      MoreItem('Electricity', 'Prepaid tokens', DPIcons.bolt, DP.green, '/electricity'),
                      MoreItem('Cable TV', 'DStv, GOtv, StarTimes', DPIcons.tv, Color(0xFFE8833A), '/cabletv'),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: PayBar(
        total: DP.naira(_selectedPlan?.price ?? 0, decimals: false),
        label: 'Buy data',
        onPressed: _openReview,
      ),
    );
  }

  Widget _bestValueCard(Plan p) {
    final selected = _selectedPlan == p;
    return Material(
      key: const ValueKey('best-value'),
      color: DP.amberBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DP.rXl),
        side: BorderSide(color: selected ? DP.green : DP.amberLine, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(DP.rXl),
        onTap: () => setState(() => _selectedPlan = p),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Container(
              width: 50,
              height: 50,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFE8833A)),
              child: const Icon(Icons.local_offer_rounded, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('BEST VALUE TODAY', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: Color(0xFFB4561A))),
                Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                  Text(_size(p) ?? p.name, style: DP.title.copyWith(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 8),
                  Text(DP.naira(p.price, decimals: false), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFFB4561A))),
                ]),
                if ((p.validity ?? '').isNotEmpty) Text('Valid for ${p.validity}', style: DP.caption.copyWith(fontSize: 11.5)),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFFE8833A), borderRadius: BorderRadius.circular(DP.rPill)),
              child: Text(selected ? 'Selected' : 'Buy', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildPlanSection() {
    const filters = ['Best offers', 'Daily', 'Weekly', 'Monthly', 'All plans'];
    final best = _bestValue;
    final plans = _planFilter == 'Best offers' ? _bestOffers : _plans.where(_matches).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OfferSection('Data plans', action: _selectedNetwork),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => DPChip(
              label: filters[i],
              selected: _planFilter == filters[i],
              height: 36,
              onTap: () => setState(() => _planFilter = filters[i]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_plansLoading)
          const DPLoading(padding: 24)
        else if (_plansError != null)
          DPLoadError(error: _plansError, onRetry: _loadPlans)
        else if (plans.isEmpty)
          DPEmptyState(
            icon: DPIcons.wifi,
            title: 'No ${_planFilter.toLowerCase()} plans',
            message: 'Try another filter.',
          )
        else
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.98,
            children: [
              for (final p in plans)
                AmountTile(
                  key: ValueKey('plan-${p.code}'),
                  main: _size(p) ?? p.name,
                  sub: p.validity ?? '',
                  price: DP.naira(p.price, decimals: false),
                  tag: p == best ? 'Best value' : null,
                  tagColor: const Color(0xFFE8833A),
                  selected: _selectedPlan == p,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedPlan = p);
                  },
                ),
            ],
          ),
      ],
    );
  }
}
