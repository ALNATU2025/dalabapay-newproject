// lib/presentation/screens/wallet/send_money_screen.dart
// Wallet-to-wallet transfer by phone or email. The recipient's name comes
// from POST /api/wallet/transfer/lookup; sending is POST /api/wallet/transfer.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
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

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            const DPTopBar(title: 'Send Money'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                    Text('Or send to a Dalabapay user', style: DP.section),
                    const SizedBox(height: 12),
                    ],
                    DPSegmented(
                      options: const ['Phone Number', 'Email'],
                      index: _mode,
                      onChanged: _setMode,
                    ),
                    const SizedBox(height: 20),
                    DPLabel(
                      byPhone ? 'Recipient Phone Number' : 'Recipient Email',
                    ),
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
                                  padding:
                                      const EdgeInsets.fromLTRB(14, 12, 14, 12),
                                  decoration: BoxDecoration(
                                    color: DP.mint,
                                    borderRadius:
                                        BorderRadius.circular(DP.rMd),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        DPIcons.checkCircle,
                                        color: DP.green,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          _recipientName!.toUpperCase(),
                                          style: const TextStyle(
                                            color: DP.green,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                          ),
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
                    const SizedBox(height: 18),
                    const DPLabel('Amount'),
                    DPField(
                      controller: _amountController,
                      hint: '0.00',
                      prefixText: '${DP.currencySymbol}  ',
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      onChanged: (_) => setState(() {}),
                      errorText:
                          over ? 'This is more than your wallet balance' : null,
                      style: TextStyle(
                        fontSize: 16,
                        color: DP.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    DPHelper(
                      'Wallet balance: ${DP.naira(_balance)}  ·  No transfer fee',
                    ),
                    const SizedBox(height: 18),
                    const DPLabel('Add Note (Optional)'),
                    DPField(
                      controller: _noteController,
                      hint: 'Enter a note...',
                      maxLength: 60,
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: DPBottomAction(
        footnote: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(DPIcons.shieldCheck, size: 16, color: DP.navyIcon),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                'Your money is safe and secure with Dalabapay',
                style: DP.caption,
              ),
            ),
          ],
        ),
        child: DPButton(
          label: 'Continue',
          loading: _lookingUp,
          onPressed: _canContinue ? _continue : null,
        ),
      ),
    );
  }
}
