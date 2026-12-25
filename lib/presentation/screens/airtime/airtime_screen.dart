// lib/presentation/screens/airtime/airtime_screen.dart
// Phone (network badge), amount tiles, offers → review → POST /api/services/airtime.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api.dart';
import '../../../core/api/catalog.dart';
import '../../../core/api/session.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/offers.dart';
import '../../widgets/payment_flow.dart';
import '../../widgets/phone_network_card.dart';

class AirtimeScreen extends StatefulWidget {
  const AirtimeScreen({super.key});

  @override
  State<AirtimeScreen> createState() => _AirtimeScreenState();
}

class _AirtimeScreenState extends State<AirtimeScreen> {
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  String? _selectedNetwork = 'MTN';

  static const List<int> _quickAmounts = [100, 200, 500, 1000, 2000, 5000];

  /// name → id ("MTN" → "mtn") from GET /api/services/networks.
  Map<String, String> _networkIds = const {
    'MTN': 'mtn',
    'Airtel': 'airtel',
    'Glo': 'glo',
    '9mobile': '9mobile',
  };
  List<Map<String, String>> _recent = [];
  ServiceLimit _limit = const ServiceLimit(minimum: 50, perTxn: 50000);

  @override
  void initState() {
    super.initState();
    _loadLookups();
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
    final limit = await Catalog.limitFor('airtime');
    final recent = await Catalog.recentRecipients('airtime');
    if (!mounted) return;
    setState(() {
      _limit = limit;
      _recent = [
        for (final t in recent)
          {
            'phone': str(t['recipient']),
            'network': str(asMap(t['metadata'])['network']),
          },
      ];
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  /// Guesses the network from the number prefix (UI nicety only).
  void _autoDetectNetwork(String v) {
    if (v.length < 4) return;
    final p = v.substring(0, 4);
    const mtn = ['0803', '0806', '0703', '0706', '0813', '0816', '0810', '0814', '0903', '0906', '0913', '0916'];
    const airtel = ['0802', '0808', '0708', '0812', '0701', '0902', '0901', '0904', '0907', '0912'];
    const glo = ['0805', '0807', '0705', '0815', '0811', '0905', '0915'];
    const nine = ['0809', '0818', '0817', '0909', '0908'];
    String? n;
    if (mtn.contains(p)) n = 'MTN';
    if (airtel.contains(p)) n = 'Airtel';
    if (glo.contains(p)) n = 'Glo';
    if (nine.contains(p)) n = '9mobile';
    if (n != null && n != _selectedNetwork) setState(() => _selectedNetwork = n);
  }

  void _openReview() {
    final phone = _phoneController.text.trim();
    final amount = double.tryParse(_amountController.text) ?? 0;
    if (_selectedNetwork == null || phone.length != 11) {
      dpSnack(context, 'Enter an 11-digit phone number', error: true);
      return;
    }
    final limitError = _limit.check(amount, DP.naira);
    if (limitError != null) {
      dpSnack(context, limitError, error: true);
      return;
    }
    final network = _selectedNetwork!;
    final networkId = _networkIds[network] ?? network.toLowerCase();
    showReviewAndPay(
      context,
      icon: DPIcons.phone,
      title: '$network airtime',
      serviceLabel: '$network Airtime',
      amount: amount,
      service: 'airtime',
      rows: [
        DPReviewRow('Phone number', phone),
        DPReviewRow('Network', '$network Nigeria'),
        DPReviewRow('Amount', DP.naira(amount)),
        const DPReviewRow('Service fee', '₦0.00'),
        DPReviewRow('Total to pay', DP.naira(amount), strong: true),
      ],
      footnote: 'Confirm the number. Delivered airtime can\'t be reversed.',
      onPay: (pin) async {
        final r = await api.post('/api/services/airtime', {
          'network': networkId,
          'phone': phone,
          'amount': amount,
          'pin': pin,
        });
        return asMap(asMap(r)['transaction']);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final amount = double.tryParse(_amountController.text) ?? 0;
    final phone = _phoneController.text.trim();
    final quick = amount == amount.roundToDouble() ? amount.toInt() : -1;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            DPTopBar(
              title: 'Airtime',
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
                    const OfferStrip('airtime'),
                    PhoneNetworkCard(
                      controller: _phoneController,
                      network: _selectedNetwork,
                      networks: _networkIds.keys.toList(),
                      note: _selectedNetwork != null && phone.length >= 4
                          ? '$_selectedNetwork Nigeria${phone == (Session.instance.user?.phone ?? '') ? ' · my number' : ''}'
                          : null,
                      onNetwork: (n) => setState(() => _selectedNetwork = n),
                      onChanged: (v) {
                        _autoDetectNetwork(v);
                        setState(() {});
                      },
                    ),
                    RecentNumbers(
                      recent: _recent,
                      current: phone,
                      onPick: (c) => setState(() {
                        _phoneController.text = c['phone']!;
                        if (_networkIds.containsKey(c['network'])) _selectedNetwork = c['network'];
                      }),
                    ),
                    const OfferSection('Top up airtime', action: 'Instant'),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.55,
                      children: [
                        for (final a in _quickAmounts)
                          AmountTile(
                            key: ValueKey('amount-$a'),
                            main: DP.naira(a, decimals: false),
                            tag: a == 1000 ? 'Popular' : null,
                            selected: quick == a,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _amountController.text = '$a');
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DPField(
                      controller: _amountController,
                      hint: 'Other amount',
                      prefixText: '₦ ',
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: TextStyle(fontSize: 17, color: DP.ink, fontWeight: FontWeight.w600),
                    ),
                    DPHelper(_limit.describe(DP.naira)),
                    if (amount > 0) ...[
                      const SizedBox(height: 12),
                      WalletCommissionCard(amount: amount, service: 'airtime'),
                    ],
                    const PromoBanners('airtime', margin: EdgeInsets.only(top: 14)),
                    const OfferSection('More for you'),
                    const MoreForYou([
                      MoreItem('Data', 'Daily to monthly bundles', DPIcons.wifi, DP.navy, '/data'),
                      MoreItem('International', 'Airtime abroad', DPIcons.globe, DP.green, '/international-airtime'),
                      MoreItem('Electricity', 'Prepaid tokens', DPIcons.bolt, Color(0xFFE8833A), '/electricity'),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: PayBar(
        total: DP.naira(amount, decimals: amount != amount.roundToDouble()),
        label: 'Buy airtime',
        onPressed: _openReview,
      ),
    );
  }
}
