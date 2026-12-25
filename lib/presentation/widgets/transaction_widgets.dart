// lib/presentation/widgets/transaction_widgets.dart
// Transaction list helpers and the receipt sheet. Rows take the
// transaction JSON returned by the API.
import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../ui/ui.dart';
import 'payment_flow.dart';
import 'receipt_share.dart';

bool txIsCredit(Map<String, dynamic> t) =>
    t['isCredit'] == true || t['direction'] == 'credit';

/// The transaction's currency ("NGN"/"SLE"), for formatting its amounts.
String txCurrency(Map<String, dynamic> t) =>
    t['currency']?.toString() ?? DP.currency;

/// Formats an amount of [t] in its own currency.
String txMoney(Map<String, dynamic> t, num? v) => DP.moneyIn(v, txCurrency(t));

bool txIsCommissionWallet(Map<String, dynamic> t) => t['wallet'] == 'commission';

IconData transactionIcon(String type) {
  final t = type.toLowerCase();
  if (t.contains('airtime')) return DPIcons.smartphone;
  if (t.contains('data')) return DPIcons.wifi;
  if (t.contains('electric')) return DPIcons.bolt;
  if (t.contains('cable') || t.contains('tv')) return DPIcons.tv;
  if (t.contains('education')) return DPIcons.school;
  if (t.contains('insurance')) return DPIcons.shield;
  if (t.contains('commission') || t.contains('referral')) {
    return DPIcons.sparkle;
  }
  if (t == 'transfer_in' || t == 'refund' || t == 'admin_credit') {
    return DPIcons.downLeft;
  }
  if (t.contains('transfer') || t == 'admin_debit') return DPIcons.upRight;
  if (t.contains('international')) return DPIcons.smartphone;
  if (t.contains('fund') || t.contains('wallet')) return DPIcons.downLeft;
  return DPIcons.receipt;
}

/// The brand logo for a transaction: the network, TV, exam body or mobile
/// money wallet it was for (from its metadata or description), else null.
String? txLogo(Map<String, dynamic> t) {
  final m = t['metadata'] is Map ? (t['metadata'] as Map) : const {};
  final hay = [
    m['network'], m['provider'], m['operator'], m['product'], m['methodName'], m['method'], m['payoutProvider'], m['channel'],
    t['description'],
  ].where((e) => e != null).join(' ').toLowerCase();
  bool has(String w) => hay.contains(w);
  if (has('dstv')) return DPAssets.dstv;
  if (has('gotv')) return DPAssets.gotv;
  if (has('startimes')) return DPAssets.startimes;
  if (has('waec')) return DPAssets.waec;
  if (has('orange')) return 'assets/images/orange_money.png';
  if (has('afrimoney') || has('africell')) return 'assets/images/afrimoney.png';
  if (has('qmoney') || has('q-money') || has('qcell')) return 'assets/images/qmoney.png';
  if (has('9mobile') || has('etisalat')) return DPAssets.nineMobile;
  if (has('mtn')) return DPAssets.mtn;
  if (has('airtel')) return DPAssets.airtel;
  if (RegExp(r'\bglo\b').hasMatch(hay)) return DPAssets.glo;
  return null;
}

/// Icon when there's no brand logo.
IconData txFallbackIcon(Map<String, dynamic> t) {
  final type = str(t['type']).toLowerCase();
  final m = t['metadata'] is Map ? (t['metadata'] as Map) : const {};
  final method = '${m['method'] ?? ''} ${t['description'] ?? ''}'.toLowerCase();
  if (type == 'wallet_funding' || type == 'transfer_out' || type == 'transfer_in' || type.contains('payout')) {
    if (method.contains('bank') || method.contains('transfer') || method.contains('kuda')) return Icons.account_balance_rounded;
  }
  if (type == 'admin_credit' || type == 'admin_debit' || method.contains('assisted') || method.contains('manual')) {
    return Icons.account_balance_wallet_rounded;
  }
  if (type == 'agent_bonus') return Icons.storefront_rounded;
  return transactionIcon(type);
}

/// Round logo (or icon) with a small credit / debit arrow badge.
class TxLogo extends StatelessWidget {
  final Map<String, dynamic> tx;
  final double size;
  const TxLogo({super.key, required this.tx, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final credit = txIsCredit(tx);
    final failed = DPStatus.labelFor(tx['status'] as String?) == 'Failed';
    final logo = txLogo(tx);
    final manual = {'admin_credit', 'admin_debit'}.contains(str(tx['type']));
    final tone = failed ? DP.muted : (credit ? DP.green : const Color(0xFF2563EB));
    final badge = failed ? DP.muted : (credit ? DP.green : DP.red);
    return SizedBox(
      width: size + 4,
      height: size + 4,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: logo != null ? Colors.white : null,
              gradient: logo != null
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [tone.withValues(alpha: DP.isDark ? 0.30 : 0.16), tone.withValues(alpha: DP.isDark ? 0.12 : 0.05)],
                    ),
              border: Border.all(color: logo != null ? DP.borderSoft : tone.withValues(alpha: 0.25)),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: logo != null
                ? Opacity(
                    opacity: failed ? 0.45 : 1,
                    child: Padding(
                      padding: EdgeInsets.all(size * 0.12),
                      child: Image.asset(logo, fit: BoxFit.contain, errorBuilder: (_, __, ___) => Icon(txFallbackIcon(tx), color: tone)),
                    ),
                  )
                : manual
                    ? Padding(padding: EdgeInsets.all(size * 0.22), child: Opacity(opacity: failed ? 0.45 : 1, child: DPLogoMark(size: size * 0.56)))
                    : Icon(txFallbackIcon(tx), size: size * 0.48, color: tone),
          ),
          // Credit / debit arrow.
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.42,
              height: size * 0.42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: badge,
                border: Border.all(color: DP.surface, width: 2),
              ),
              child: Icon(
                failed ? Icons.close_rounded : (credit ? Icons.south_west_rounded : Icons.north_east_rounded),
                size: size * 0.24,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String transactionTypeLabel(String type) {
  switch (type) {
    case 'airtime':
      return 'Airtime Purchase';
    case 'data':
      return 'Data Purchase';
    case 'cable':
      return 'Cable TV Purchase';
    case 'electricity':
      return 'Electricity Purchase';
    case 'education':
      return 'Education Purchase';
    case 'insurance':
      return 'Insurance Purchase';
    case 'international':
      return 'International Airtime';
    case 'transfer':
    case 'transfer_out':
      return 'Money Sent';
    case 'transfer_in':
      return 'Money Received';
    case 'wallet_funding':
      return 'Fund Wallet';
    case 'commission':
      return 'Commission Credit';
    case 'commission_withdrawal':
      return 'Commission to Wallet';
    case 'referral_bonus':
      return 'Referral Bonus';
    case 'refund':
      return 'Refund';
    case 'agent_bonus':
      return 'Agent Bonus';
    case 'admin_credit':
      return 'Wallet Credit';
    case 'admin_debit':
      return 'Wallet Debit';
    case 'sl_airtime':
      return 'Airtime Purchase';
    case 'sl_data':
      return 'Data Purchase';
    case 'sl_electricity':
      return 'EDSA Electricity';
    case 'sl_cable':
      return 'Cable TV Purchase';
  }
  return 'Transaction';
}

/// One row in a transaction list. Credits are green, debits stay in the
/// ink colour (calmer than red for everyday spending), failed payments are
/// struck through, and anything not yet successful gets a status pill.
class TransactionRow extends StatelessWidget {
  final Map<String, dynamic> tx;
  final bool detailed;

  /// History page: a status pill on every row (Successful too), and the
  /// time with who or what it was for under the name.
  final bool history;
  const TransactionRow({super.key, required this.tx, this.detailed = false, this.history = false});

  @override
  Widget build(BuildContext context) {
    final isCredit = txIsCredit(tx);
    final amount = toDouble(tx['amount']);
    final type = str(tx['type']);
    final date = parseDate(tx['createdAt']);
    final status = DPStatus.labelFor(tx['status'] as String?);
    final failed = status == 'Failed';
    final settled = status == 'Successful';
    final amountColor = failed ? DP.muted : (isCredit ? DP.green : DP.ink);
    final earnings = txIsCommissionWallet(tx);

    return Semantics(
      button: true,
      label:
          '${str(tx['description'], transactionTypeLabel(type))}, ${isCredit ? 'received' : 'paid'} ${txMoney(tx, amount)}, $status, ${dateTimeLabel(date)}',
      excludeSemantics: true,
      child: DPListRow(
        onTap: () => showTransactionReceipt(context, tx),
        padding: const EdgeInsets.symmetric(vertical: 12),
        subtitleMaxLines: 1,
        leading: TxLogo(tx: tx, size: detailed ? 46 : 44),
        title: str(tx['description'], transactionTypeLabel(type)),
        subtitle: history
            ? [_time(date), if (str(tx['recipient']).isNotEmpty) _mask(str(tx['recipient'])) else transactionTypeLabel(type)].join(' · ')
            : detailed
            ? '${transactionTypeLabel(type)} · ${_time(date)}'
            : '${timeAgo(date)}${earnings ? '  •  Earnings' : ''}',
        trailing: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${failed ? '' : (isCredit ? '+ ' : '- ')}${txMoney(tx, amount)}',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: amountColor,
                decoration: failed ? TextDecoration.lineThrough : null,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (!settled || history) ...[
              const SizedBox(height: 4),
              DPStatusPill(failed ? 'Failed · no debit' : status),
            ],
          ],
        ),
      ),
    );
  }

  /// 08031234567 → 0803•••4567 (long numbers only).
  static String _mask(String v) =>
      RegExp(r'^\d{9,}$').hasMatch(v) ? '${v.substring(0, 4)}•••${v.substring(v.length - 4)}' : v;

  static String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

/// Small coloured pill for a status word ("Pending", "Failed").
class DPStatusPill extends StatelessWidget {
  final String label;
  const DPStatusPill(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = DPStatus.colorFor(label.split(' ').first);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: DP.isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(DP.rPill),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: c),
      ),
    );
  }
}

/// Day heading inside a transaction list ("Today", "Yesterday"…).
class TransactionDayHeader extends StatelessWidget {
  final DateTime day;
  const TransactionDayHeader(this.day, {super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 2, 6),
        child: Text(
          dayLabel(day).toUpperCase(),
          style: DP.tiny.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.8),
        ),
      ),
    );
  }
}

/// Receipt bottom sheet for a transaction.
Future<void> showTransactionReceipt(
  BuildContext context,
  Map<String, dynamic> tx,
) {
  final amount = toDouble(tx['amount']);
  final fee = toDouble(tx['fee']);
  final commission = toDouble(tx['commission']);
  final status = DPStatus.labelFor(tx['status'] as String?);
  final kind = DPStatusHero.kindFor(status);
  final date = parseDate(tx['createdAt']);
  final meta = asMap(tx['metadata']);
  final target = tx['recipient']?.toString();
  final token = meta['token']?.toString();
  final pins = asList(meta['pins']);
  final description = str(tx['description'], transactionTypeLabel(str(tx['type'])));

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    // Receipt on the app background: gradient glows + floating logo.
    backgroundColor: Colors.transparent,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(DP.rXl)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => DPScreenBackground(child: SafeArea(
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            const DPSheetHandle(),
            const SizedBox(height: 8),
            const Center(child: DPWordmark(height: 26)),
            const SizedBox(height: 18),
            Center(child: DPStatusHero(kind: kind, size: 76)),
            const SizedBox(height: 12),
            Text(
              description,
              textAlign: TextAlign.center,
              style: DP.body.copyWith(color: DP.muted),
            ),
            const SizedBox(height: 4),
            Text(
              txMoney(tx, amount),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: DP.ink,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: DPStatus.colorFor(status).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: DPStatus.colorFor(status),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            DPBrandPanel(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                children: [
                  DPSummaryRow(
                    'Type',
                    transactionTypeLabel(str(tx['type'])),
                  ),
                  if (target != null && target.isNotEmpty)
                    DPSummaryRow('Recipient', target),
                  if (meta['accountName'] != null) DPSummaryRow('Account name', str(meta['accountName'])),
                  if (meta['bankName'] != null) DPSummaryRow('Bank', str(meta['bankName'])),
                  for (final r in ReceiptData.transferRows(tx)) DPSummaryRow(r.label, r.value),
                  if (meta['customerName'] != null)
                    DPSummaryRow('Customer', str(meta['customerName'])),
                  if (meta['plan'] != null) DPSummaryRow('Plan', str(meta['plan'])),
                  if (token != null) DPSummaryRow('Token', token),
                  if (meta['units'] != null) DPSummaryRow('Units', str(meta['units'])),
                  for (final p in pins)
                    DPSummaryRow('PIN', '${p['pin']}${p['serial'] != null ? ' (S/N ${p['serial']})' : ''}'),
                  if (meta['certificateNumber'] != null)
                    DPSummaryRow('Certificate', str(meta['certificateNumber'])),
                  if (meta['note'] != null && str(meta['note']).isNotEmpty)
                    DPSummaryRow('Note', str(meta['note'])),
                  DPSummaryRow('Date & time', dateTimeLabel(date)),
                  DPSummaryRow('Reference', str(tx['reference'])),
                  DPSummaryRow('Fee', txMoney(tx, fee)),
                  if (commission > 0)
                    DPSummaryRow('Commission earned', txMoney(tx, commission),
                        valueColor: DP.green),
                  if (tx['refunded'] == true)
                    const DPSummaryRow('Refund', 'Returned to wallet'),
                  DPSummaryRow('Total', txMoney(tx, txIsCredit(tx) ? amount : amount + fee), strong: true),
                ],
              ),
            ),
            const SizedBox(height: 18),
            DPButton(
              label: 'Share Receipt',
              icon: DPIcons.share,
              onPressed: () => showReceiptShareOptions(ctx, ReceiptData.fromTxn(tx), text: receiptText(tx, title: description)),
            ),
            const SizedBox(height: 10),
            DPOutlineButton(
              label: 'Report an issue',
              icon: DPIcons.flag,
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, '/user-disputes',
                    arguments: tx['id']);
              },
            ),
          ],
        ),
      )),
    ),
  );
}
