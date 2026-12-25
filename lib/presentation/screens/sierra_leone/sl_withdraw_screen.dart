// lib/presentation/screens/sierra_leone/sl_withdraw_screen.dart
// Withdraw from the Dalabapay wallet to your own mobile money (Orange Money,
// Afrimoney, QMoney) or a Sierra Leone bank account, paid out through Monime.
//   GET  /api/payouts/banks?country=SL&type=mobile_money  → Orange Money, Afrimoney, QMoney
//   GET  /api/payouts/banks?country=SL&type=bank          → banks Monime pays to
//   POST /api/payouts/fee    { country, amount, accountType } → fee and total
//   POST /api/payouts/quote  → quoteToken
//   POST /api/payouts/send   { quoteToken, pin }
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/async_view.dart';
import '../../widgets/payment_flow.dart';
import '../../widgets/photo_banner.dart';
import 'sl_instant_topup.dart' show MobileMoneyTile, mobileMoneyGrid;

/// "+23276123456" / "23276123456" → "076123456".
String slLocalNumber(String? phone) {
  final d = (phone ?? '').replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('232') && d.length == 11) return '0${d.substring(3)}';
  if (d.length == 8) return '0$d';
  return d;
}

class SlWithdrawScreen extends StatefulWidget {
  const SlWithdrawScreen({super.key});

  @override
  State<SlWithdrawScreen> createState() => _SlWithdrawScreenState();
}

class _SlWithdrawScreenState extends State<SlWithdrawScreen> {
  final _number = TextEditingController(text: slLocalNumber(Session.instance.user?.phone));
  final _amount = TextEditingController();
  final _account = TextEditingController();
  final _accountName = TextEditingController(text: Session.instance.user?.fullName.trim() ?? '');
  String? _provider; // m17 / m18 / m13
  // Name check: who owns the number / account, from the provider.
  String? _checkedName;
  String? _checkError;
  bool _checking = false;
  Timer? _checkTimer;
  int _checkSeq = 0;
  bool _toBank = false;
  Map<String, dynamic>? _bank;
  bool _busy = false;
  Map<String, dynamic>? _fee;
  String? _feeError;
  Timer? _feeTimer;
  int _feeSeq = 0;

  @override
  void dispose() {
    _number.dispose();
    _amount.dispose();
    _account.dispose();
    _accountName.dispose();
    _feeTimer?.cancel();
    _checkTimer?.cancel();
    super.dispose();
  }

  String get _cleanNumber => _number.text.replaceAll(RegExp(r'[\s-]'), '');
  String get _cleanAccount => _account.text.replaceAll(RegExp(r'[\s-]'), '');
  String get _accountType => _toBank ? 'bank' : 'mobile_money';

  /// The provider and number to check now, or null when not ready.
  (String, String)? get _checkTarget {
    if (_toBank) {
      final code = _bank == null ? '' : str(_bank!['code']);
      return code.isNotEmpty && RegExp(r'^\d{6,20}$').hasMatch(_cleanAccount) ? (code, _cleanAccount) : null;
    }
    final code = _provider ?? '';
    return code.isNotEmpty && RegExp(r'^0\d{8}$').hasMatch(_cleanNumber) ? (code, _cleanNumber) : null;
  }

  /// After a short pause, ask the provider whose number / account it is.
  void _scheduleCheck() {
    _checkTimer?.cancel();
    _checkSeq++;
    setState(() {
      _checkedName = null;
      _checkError = null;
      _checking = false;
    });
    if (_checkTarget == null) return;
    _checkTimer = Timer(const Duration(milliseconds: 600), _check);
  }

  Future<void> _check() async {
    final target = _checkTarget;
    if (target == null) return;
    final seq = ++_checkSeq;
    setState(() => _checking = true);
    try {
      final r = asMap(await api.post('/api/payouts/lookup', {'country': 'SL', 'bankCode': target.$1, 'accountNumber': target.$2}));
      if (!mounted || seq != _checkSeq) return;
      final name = str(r['accountName']).trim();
      setState(() {
        _checking = false;
        if (r['notFound'] == true) {
          _checkError = str(r['message']).isEmpty ? 'Enter a correct account number.' : str(r['message']);
        } else if (name.isNotEmpty) {
          _checkedName = name;
          if (_toBank) _accountName.text = name;
        }
      });
    } catch (_) {
      // The check is a help, not a gate: carry on without a name.
      if (mounted && seq == _checkSeq) setState(() => _checking = false);
    }
  }

  Widget _nameCheck() {
    if (_checking) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(children: [
          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 8),
          Text('Checking the name…', style: DP.caption),
        ]),
      );
    }
    if (_checkError != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.error_outline_rounded, color: DP.red, size: 18),
          const SizedBox(width: 6),
          Expanded(child: Text(_checkError!, style: DP.caption.copyWith(color: DP.red, fontWeight: FontWeight.w600))),
        ]),
      );
    }
    if (_checkedName != null) {
      return Container(
        key: const ValueKey('withdraw-name'),
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: DP.green.withValues(alpha: DP.isDark ? 0.16 : 0.08),
          borderRadius: BorderRadius.circular(DP.rMd),
          border: Border.all(color: DP.green.withValues(alpha: 0.35)),
        ),
        child: Row(children: [
          const Icon(Icons.verified_rounded, color: DP.green, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(_checkedName!, style: DP.bodyStrong.copyWith(fontSize: 14, color: DP.green))),
        ]),
      );
    }
    return const SizedBox.shrink();
  }

  void _setToBank(bool v) {
    if (v == _toBank) return;
    setState(() {
      _toBank = v;
      _fee = null;
      _feeError = null;
    });
    if ((double.tryParse(_amount.text) ?? 0) > 0) _loadFee();
    _scheduleCheck();
  }

  Future<void> _pickBank(List<Map<String, dynamic>> banks) async {
    final b = await dpPickFromList<Map<String, dynamic>>(
      context,
      title: 'Choose your bank',
      items: banks,
      labelOf: (b) => str(b['name']),
      selected: _bank,
      searchable: banks.length > 8,
    );
    if (b != null) {
      setState(() => _bank = b);
      _scheduleCheck();
    }
  }

  void _amountChanged(String _) {
    _feeTimer?.cancel();
    _feeTimer = Timer(const Duration(milliseconds: 600), _loadFee);
  }

  Future<void> _loadFee() async {
    final amount = double.tryParse(_amount.text) ?? 0;
    final seq = ++_feeSeq;
    if (amount <= 0) {
      setState(() {
        _fee = null;
        _feeError = null;
      });
      return;
    }
    try {
      final r = asMap(await api.post('/api/payouts/fee', {'country': 'SL', 'amount': amount, 'accountType': _accountType}));
      if (!mounted || seq != _feeSeq) return;
      setState(() {
        _fee = r;
        _feeError = null;
      });
    } catch (e) {
      if (!mounted || seq != _feeSeq) return;
      setState(() {
        _fee = null;
        _feeError = errorMessage(e);
      });
    }
  }

  double _serviceFee(Map<String, dynamic> b) => toDouble(asMap(b['cashwyre'])['feeInYourCurrency']) + toDouble(b['dalabapayFee']);

  Future<void> _withdraw(List<Map<String, dynamic>> providers) async {
    FocusScope.of(context).unfocus();
    final amount = double.tryParse(_amount.text) ?? 0;
    final chosen = providers.where((p) => str(p['code']) == _provider).toList();
    final holder = _accountName.text.trim();
    String? err;
    if (_toBank) {
      if (_bank == null) {
        err = 'Choose your bank';
      } else if (!RegExp(r'^\d{6,20}$').hasMatch(_cleanAccount)) {
        err = 'Enter your bank account number';
      } else if (holder.length < 3) {
        err = 'Enter the name on the bank account';
      }
    } else if (chosen.isEmpty) {
      err = 'Choose where to send the money';
    } else if (!RegExp(r'^0\d{8}$').hasMatch(_cleanNumber)) {
      err = 'Enter your mobile money number, e.g. 076123456';
    }
    if (err == null && _checkError != null) err = _checkError;
    if (err == null && amount <= 0) err = 'Enter the amount to withdraw';
    if (err != null) {
      dpSnack(context, err, error: true);
      return;
    }
    final p = _toBank ? _bank! : chosen.first;
    final dest = str(p['name']);
    final number = _toBank ? _cleanAccount : _cleanNumber;
    final name = _toBank ? holder : (Session.instance.user?.fullName.trim() ?? '');
    setState(() => _busy = true);
    Map<String, dynamic> q;
    try {
      q = asMap(await api.post('/api/payouts/quote', {
        'country': 'SL',
        'accountType': _accountType,
        'bankCode': p['code'],
        'accountNumber': number,
        'accountName': name.length >= 2 ? name : 'Dalabapay customer',
        'amount': amount,
        'narration': 'Dalabapay withdrawal',
      }));
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        dpSnack(context, errorMessage(e), error: true);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    final charge = toDouble(q['charge']);
    final b = asMap(q['breakdown']);
    final txn = await showReviewAndPay(
      context,
      icon: _toBank ? DPIcons.bank : DPIcons.smartphone,
      title: 'Withdraw to $dest',
      serviceLabel: 'Withdrawal · $dest',
      amount: charge,
      service: 'sl_payout',
      rows: [
        DPReviewRow(_toBank ? 'Bank' : dest, _toBank ? dest : number),
        if (!_toBank && _checkedName != null) DPReviewRow('Name', _checkedName!),
        if (_toBank) DPReviewRow('Account number', number),
        if (_toBank) DPReviewRow('Account name', name),
        DPReviewRow('You receive', DP.naira(amount)),
        if (b.isNotEmpty) DPReviewRow('Fee', DP.naira(_serviceFee(b))),
        DPReviewRow('Total from wallet', DP.naira(charge), strong: true),
      ],
      footnote: _toBank
          ? 'Check the account number and name. Money sent to the wrong account may not be recoverable.'
          : 'Check the number. Money sent to the wrong number may not be recoverable.',
      successTitle: 'Withdrawal sent',
      successSubtitle: 'The money is on its way to your ${_toBank ? '$dest account' : dest}. We\'ll notify you when it arrives.',
      onPay: (pin) async {
        final r = await api.post('/api/payouts/send', {'quoteToken': q['quoteToken'], 'pin': pin});
        return asMap(asMap(r)['transaction']);
      },
    );
    if (txn != null && mounted && str(txn['status']) != 'failed') Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            DPTopBar(
              title: 'Withdraw',
              actionLabel: 'History',
              onAction: () => Navigator.pushNamed(context, '/transactions'),
            ),
            Expanded(
              child: AsyncView<(List<Map<String, dynamic>>, List<Map<String, dynamic>>)>(
                load: () async {
                  final momo = asList(await api.get('/api/payouts/banks', query: {'country': 'SL', 'type': 'mobile_money'}));
                  // Banks are optional: Withdraw still works without them.
                  var banks = <Map<String, dynamic>>[];
                  try {
                    banks = asList(await api.get('/api/payouts/banks', query: {'country': 'SL', 'type': 'bank'}));
                  } catch (_) {}
                  return (momo, banks);
                },
                builder: (context, lists, _) => _body(lists.$1, lists.$2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(List<Map<String, dynamic>> providers, List<Map<String, dynamic>> banks) {
    if (providers.isEmpty && banks.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: DPEmptyState(
          icon: DPIcons.wallet,
          title: 'Withdrawals open soon',
          message: 'Withdrawals to mobile money and banks are being switched on. Please check back shortly.',
        ),
      );
    }
    if (providers.isEmpty) _toBank = true; // banks only
    final fee = _fee;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      children: [
        const PhotoBanner(
          key: ValueKey('withdraw-banner'),
          tag: 'Withdraw',
          title: 'Your money,\non your phone',
          subtitle: 'Cash out to mobile money or your bank.',
          cta: null,
          photo: 'assets/images/banner_wow.jpg',
          photoAlignment: Alignment(0, -0.5),
          colors: [Color(0xFF2A0A2E), Color(0xFF7A1F6E)],
          accent: Color(0xFFF0ABFC),
          chip: 'Instant',
          chipIcon: Icons.bolt_rounded,
          height: 150,
        ),
        const SizedBox(height: 16),
        DPCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const DPIconBadge(DPIcons.wallet, size: 42, iconSize: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Wallet balance', style: DP.caption),
                    Text(DP.naira(Session.instance.user?.balance ?? 0), style: DP.bodyStrong.copyWith(fontSize: 18)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const DPLabel('Withdraw to'),
        if (banks.isNotEmpty && providers.isNotEmpty) ...[
          DPSegmented(
            options: const ['Mobile money', 'Bank account'],
            index: _toBank ? 1 : 0,
            onChanged: (i) => _setToBank(i == 1),
          ),
          const SizedBox(height: 14),
        ],
        if (_toBank) ...[
          const DPLabel('Bank'),
          DPSelectField(
            key: const ValueKey('withdraw-bank'),
            value: _bank == null ? null : str(_bank!['name']),
            hint: 'Choose your bank',
            leading: const Icon(DPIcons.bank, size: 20),
            onTap: () => _pickBank(banks),
          ),
          const SizedBox(height: 16),
          const DPLabel('Account number'),
          DPField(
            controller: _account,
            hint: 'Your bank account number',
            onChanged: (_) => _scheduleCheck(),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d ]')), LengthLimitingTextInputFormatter(24)],
          ),
          _nameCheck(),
          const SizedBox(height: 16),
          const DPLabel('Account name'),
          DPField(
            controller: _accountName,
            hint: 'Name on the bank account',
            textCapitalization: TextCapitalization.words,
          ),
          DPHelper(_checkedName != null ? 'Filled in from your bank.' : 'Must match the name on your bank account.'),
        ] else ...[
          mobileMoneyGrid([for (final p in providers) _providerCard(p)]),
          const SizedBox(height: 20),
          const DPLabel('Your mobile money number'),
          DPField(
            controller: _number,
            hint: DPCountry.sierraLeone.phoneHint,
            keyboardType: TextInputType.phone,
            onChanged: (_) => _scheduleCheck(),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d ]')), LengthLimitingTextInputFormatter(12)],
          ),
          _nameCheck(),
        ],
        const SizedBox(height: 16),
        const DPLabel('Amount'),
        DPField(
          controller: _amount,
          hint: '0.00',
          prefixText: '${DP.currencySymbol} ',
          onChanged: _amountChanged,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
        ),
        if (_feeError != null) DPHelper(_feeError!),
        if (fee != null) ...[
          const SizedBox(height: 12),
          DPCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _line('Fee', DP.naira(_serviceFee(fee))),
                const SizedBox(height: 6),
                _line('Total from wallet', DP.naira(toDouble(fee['total'])), strong: true),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        DPButton(
          label: 'Withdraw',
          icon: DPIcons.downLeft,
          loading: _busy,
          onPressed: () => _withdraw(providers),
        ),
        const SizedBox(height: 12),
        DPBanner(
          _toBank
              ? 'Bank transfers can take longer than mobile money to arrive.'
              : 'Money arrives in your mobile money account, usually within a minute.',
          tone: DPTone.info,
          icon: DPIcons.info,
        ),
      ],
    );
  }

  Widget _line(String a, String b, {bool strong = false}) => Row(
        children: [
          Expanded(child: Text(a, style: strong ? DP.bodyStrong : DP.caption)),
          Text(b, style: strong ? DP.bodyStrong : DP.body),
        ],
      );

  Widget _providerCard(Map<String, dynamic> p) {
    final code = str(p['code']);
    return MobileMoneyTile(
      key: ValueKey('withdraw-$code'),
      nameOrId: code,
      label: str(p['name']),
      selected: _provider == code,
      onTap: () {
        setState(() => _provider = code);
        _scheduleCheck();
      },
    );
  }
}
