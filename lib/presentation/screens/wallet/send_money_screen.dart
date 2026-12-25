// lib/presentation/screens/wallet/send_money_screen.dart
// Wallet-to-wallet transfer by phone or email. The recipient's name comes
// from POST /api/wallet/transfer/lookup; sending is POST /api/wallet/transfer.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api.dart';
import '../../../core/api/catalog.dart';
import '../../../core/api/session.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/offers.dart';
import '../../widgets/payment_flow.dart';
import '../sierra_leone/sl_instant_topup.dart' show mobileMoneyLogo;

class SendMoneyScreen extends StatefulWidget {
  const SendMoneyScreen({super.key});

  @override
  State<SendMoneyScreen> createState() => _SendMoneyScreenState();
}

class _SendMoneyScreenState extends State<SendMoneyScreen> {
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  int _mode = 0; // 0 phone, 1 email
  bool _lookingUp = false;
  String? _recipientName;
  String? _lookupError;

  double get _balance => Session.instance.user?.balance ?? 0;

  double get _amount => double.tryParse(_amountController.text.trim()) ?? 0;

  String get _recipientLabel => _mode == 0
      ? _phoneController.text.trim()
      : _emailController.text.trim();

  /// Money only moves between accounts in the same country.
  DPCountry get _country => DPCountry.of(Session.instance.user?.country);

  bool get _identifierValid => _mode == 0
      ? _country.localPhone(_phoneController.text) != null
      : RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
          .hasMatch(_emailController.text.trim());

  bool get _canContinue =>
      _recipientName != null && _amount > 0 && _amount <= _balance;

  /// People you sent to recently: {phone, name}.
  List<Map<String, String>> _recent = [];

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  Future<void> _loadRecent() async {
    final r = await Catalog.recentRecipients('transfer_out');
    if (!mounted) return;
    setState(() => _recent = [
          for (final t in r)
            {
              'phone': str(t['recipient']),
              'name': str(asMap(t['metadata'])['recipientName']).isNotEmpty
                  ? str(asMap(t['metadata'])['recipientName'])
                  : str(t['description']).replaceFirst('Sent to ', ''),
            },
        ]);
  }

  void _pickRecent(Map<String, String> r) {
    _phoneController.text = _country.localPhone(r['phone']!) ?? r['phone']!;
    setState(() {
      _mode = 0;
      _recipientName = null;
      _lookupError = null;
    });
    _lookup();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _setMode(int m) => setState(() {
        _mode = m;
        _recipientName = null;
        _lookupError = null;
      });

  Map<String, dynamic> get _target => _mode == 0
      ? {'phone': _country.localPhone(_phoneController.text) ?? _phoneController.text.trim()}
      : {'email': _emailController.text.trim().toLowerCase()};

  Future<void> _lookup() async {
    if (!_identifierValid || _lookingUp) return;
    final asked = _recipientLabel;
    setState(() {
      _lookingUp = true;
      _lookupError = null;
    });
    try {
      final r = asMap(await api.post('/api/wallet/transfer/lookup', _target));
      if (!mounted || asked != _recipientLabel) return;
      setState(() {
        _lookingUp = false;
        _recipientName = str(r['fullName']);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _lookingUp = false;
        _lookupError = errorMessage(e);
      });
    }
  }

  Future<void> _continue() async {
    FocusScope.of(context).unfocus();
    final target = _target;
    final amount = _amount;
    final note = _noteController.text.trim();
    final txn = await showReviewAndPay(
      context,
      icon: DPIcons.upRight,
      title: 'To $_recipientName',
      serviceLabel: 'Wallet transfer',
      amount: _amount,
      service: 'transfer',
      payLabel: 'Send ${DP.naira(_amount)}',
      successTitle: 'Money sent',
      successSubtitle: 'Your transfer is on its way.',
      rows: [
        DPReviewRow('Recipient', _recipientName!),
        DPReviewRow(_mode == 0 ? 'Phone number' : 'Email', _recipientLabel),
        if (_noteController.text.trim().isNotEmpty)
          DPReviewRow('Note', _noteController.text.trim()),
        DPReviewRow('Transfer fee', DP.naira(0)),
        DPReviewRow('Total to pay', DP.naira(_amount), strong: true),
      ],
      footnote: 'Transfers to the wrong person may not be recoverable.',
      onPay: (pin) async {
        final r = await api.post('/api/wallet/transfer', {
          ...target,
          'amount': amount,
          if (note.isNotEmpty) 'note': note,
          'pin': pin,
        });
        return asMap(asMap(r)['transaction']);
      },
    );
    if (txn != null && mounted && txn['status'] == 'success') {
      Navigator.of(context).maybePop();
    }
  }

  /// Orange Money / Afrimoney / Bank: opens the transfer form with it chosen.
  Widget _payoutTile(String label, String type, String? code) {
    final logo = code == null ? null : mobileMoneyLogo(code, height: 26);
    return DPCard(
      key: ValueKey('send-$label'),
      onTap: () => Navigator.pushNamed(context, '/payout', arguments: {'type': type, if (code != null) 'bankCode': code}),
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
      child: Column(
        children: [
          SizedBox(
            height: 30,
            child: Center(child: logo ?? const DPIconBadge.blue(DPIcons.bank, size: 30, iconSize: 16)),
          ),
          const SizedBox(height: 8),
          Text(label, style: DP.bodyStrong.copyWith(fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _recentRow() {
    const colors = [DP.navy, DP.green, Color(0xFFE8833A), Color(0xFF6A4BD8), DP.navyIcon];
    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _recent.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (_, i) {
          final r = _recent[i];
          final parts = r['name']!.trim().split(RegExp(r'\s+'));
          final initials = parts.take(2).map((w) => w.isEmpty ? '' : w[0].toUpperCase()).join();
          return InkWell(
            key: ValueKey('recent-${r['phone']}'),
            borderRadius: BorderRadius.circular(DP.rMd),
            onTap: () => _pickRecent(r),
            child: SizedBox(
              width: 62,
              child: Column(children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: colors[i % colors.length],
                  child: Text(initials.isEmpty ? '?' : initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 6),
                Text(parts.first, maxLines: 1, overflow: TextOverflow.ellipsis, style: DP.caption.copyWith(fontSize: 11.5, fontWeight: FontWeight.w600, color: DP.ink)),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(gradient: DP.heroGradient, borderRadius: BorderRadius.circular(DP.rXxl)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('TO ANY DALABAPAY USER', style: TextStyle(color: Color(0xFF7CF0C1), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
            const SizedBox(height: 4),
            const Text('Free and instant', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Balance ${DP.naira(_balance)}', style: const TextStyle(color: Color(0xFFCFE0FF), fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ),
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.14), border: Border.all(color: Colors.white24, width: 4)),
          child: const Icon(Icons.send_rounded, color: Colors.white),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final over = _amount > _balance;
    final byPhone = _mode == 0;
    final spinner = const Padding(
      padding: EdgeInsets.all(14),
      child: SizedBox(
        width: 18,
        height: 18,
        child: DPLogoLoader(size: 24, ring: false),
      ),
    );
    const quick = [1000, 5000, 10000, 20000];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            DPTopBar(
              title: 'Send money',
              actionLabel: 'History',
              onAction: () => Navigator.pushNamed(context, '/transactions'),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const OfferStrip('send'),
                    // Bank / mobile money transfers: Sierra Leone accounts only.
                    if (Session.instance.isSierraLeone) ...[
                    Text('Send to mobile money or a bank', style: DP.section),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _payoutTile('Orange Money', 'mobile_money', 'm17')),
                        const SizedBox(width: 10),
                        Expanded(child: _payoutTile('Afrimoney', 'mobile_money', 'm18')),
                        const SizedBox(width: 10),
                        Expanded(child: _payoutTile('Bank', 'bank', null)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    ] else
                      _hero(),
                    if (_recent.isNotEmpty) ...[
                      const OfferSection('Recent'),
                      _recentRow(),
                    ],
                    const OfferSection('Who are you sending to?'),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: DP.surface, borderRadius: BorderRadius.circular(DP.rXl), border: Border.all(color: DP.border)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    DPSegmented(
                      options: const ['Phone number', 'Email'],
                      index: _mode,
                      onChanged: _setMode,
                    ),
                    const SizedBox(height: 12),
                    if (byPhone)
                      DPField(
                        key: const ValueKey('phone'),
                        controller: _phoneController,
                        hint: 'e.g. ${_country.phoneHint.replaceAll(' ', '')}',
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(13),
                        ],
                        prefix: const Icon(DPIcons.user, size: 20),
                        onChanged: (_) {
                          setState(() {
                            _recipientName = null;
                            _lookupError = null;
                          });
                          if (_identifierValid) _lookup();
                        },
                        suffix: _lookingUp ? spinner : null,
                      )
                    else
                      DPField(
                        key: const ValueKey('email'),
                        controller: _emailController,
                        hint: 'name@email.com',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        prefix: const Icon(DPIcons.mail, size: 20),
                        onChanged: (_) => setState(() {
                          _recipientName = null;
                          _lookupError = null;
                        }),
                        onSubmitted: (_) => _lookup(),
                        suffix: _lookingUp
                            ? spinner
                            : IconButton(
                                tooltip: 'Find recipient',
                                icon: const Icon(DPIcons.search),
                                onPressed: _lookup,
                              ),
                      ),
                    AnimatedSize(
                      duration: DPMotion.base,
                      curve: DPMotion.curve,
                      child: _recipientName != null
                          ? Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: DPAppear(
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                                  decoration: BoxDecoration(color: DP.mint, borderRadius: BorderRadius.circular(DP.rMd)),
                                  child: Row(
                                    children: [
                                      const Icon(DPIcons.checkCircle, color: DP.green, size: 20),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          _recipientName!.toUpperCase(),
                                          style: const TextStyle(color: DP.green, fontWeight: FontWeight.w700, fontSize: 13.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                    if (_lookupError != null)
                      DPHelper(_lookupError!, color: DP.red, icon: DPIcons.alert),
                      ]),
                    ),
                    const OfferSection('Amount'),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: DP.surface, borderRadius: BorderRadius.circular(DP.rXl), border: Border.all(color: DP.border)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        TextField(
                          key: const ValueKey('amount'),
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: DP.ink),
                          decoration: InputDecoration(
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Text(DP.currencySymbol, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: DP.ink)),
                            ),
                            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                            hintText: '0.00',
                            hintStyle: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: DP.faint),
                            border: InputBorder.none,
                            isDense: true,
                            errorText: over ? 'This is more than your wallet balance' : null,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(children: [
                          for (var i = 0; i < quick.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(
                              child: DPChip(
                                label: DP.naira(quick[i], decimals: false),
                                selected: _amount == quick[i],
                                height: 36,
                                onTap: () => setState(() => _amountController.text = '${quick[i]}'),
                              ),
                            ),
                          ],
                        ]),
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(child: Text('Balance ${DP.naira(_balance)}', style: DP.caption.copyWith(fontSize: 11.5))),
                          Text('Fee ${DP.naira(0, decimals: false)} · instant', style: DP.caption.copyWith(fontSize: 11.5, color: DP.green, fontWeight: FontWeight.w700)),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    DPField(
                      controller: _noteController,
                      hint: 'Add a note (optional)',
                      maxLength: 60,
                    ),
                    const PromoBanners('send', margin: EdgeInsets.only(top: 14)),
                    if (!Session.instance.isSierraLeone)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(children: [
                          Icon(DPIcons.bank, size: 16, color: DP.muted),
                          const SizedBox(width: 8),
                          Expanded(child: Text('Transfers to other banks are coming soon.', style: DP.caption)),
                        ]),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: PayBar(
        total: DP.naira(_amount),
        caption: 'You send',
        label: _lookingUp ? 'Checking…' : 'Continue',
        onPressed: _canContinue && !_lookingUp ? _continue : null,
      ),
    );
  }
}
