// Transaction logos, support banner and the dark mode switch.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dalabapay/presentation/widgets/support_banner.dart';
import 'package:dalabapay/presentation/widgets/transaction_widgets.dart';
import 'package:dalabapay/ui/ui.dart';

import 'screenshot_helpers.dart';

final _txs = <Map<String, dynamic>>[
  {'type': 'cable', 'direction': 'debit', 'amount': 15700, 'status': 'success', 'description': 'DStv Compact', 'metadata': {'provider': 'DStv'}, 'createdAt': '2026-11-29T09:00:00Z'},
  {'type': 'airtime', 'direction': 'debit', 'amount': 1000, 'status': 'success', 'description': 'MTN Airtime', 'metadata': {'network': 'MTN'}, 'createdAt': '2026-11-29T08:00:00Z'},
  {'type': 'wallet_funding', 'direction': 'credit', 'amount': 50000, 'status': 'success', 'description': 'Wallet funded', 'metadata': {'method': 'bank_transfer'}, 'createdAt': '2026-11-29T07:00:00Z'},
  {'type': 'wallet_funding', 'direction': 'credit', 'amount': 200, 'status': 'success', 'description': 'Orange Money top-up', 'metadata': {'methodName': 'Orange Money'}, 'currency': 'SLE', 'createdAt': '2026-11-29T06:00:00Z'},
  {'type': 'admin_credit', 'direction': 'credit', 'amount': 5000, 'status': 'success', 'description': 'Wallet credit by Dalabapay', 'createdAt': '2026-11-29T05:00:00Z'},
  {'type': 'electricity', 'direction': 'debit', 'amount': 3000, 'status': 'failed', 'description': 'Ikeja Electric Prepaid', 'createdAt': '2026-11-29T04:00:00Z'},
];

void main() {
  setUpAll(loadTestFonts);

  test('logos come from metadata or description', () {
    expect(txLogo(_txs[0]), DPAssets.dstv);
    expect(txLogo(_txs[1]), DPAssets.mtn);
    expect(txLogo(_txs[2]), isNull);
    expect(txFallbackIcon(_txs[2]), Icons.account_balance_rounded);
    expect(txLogo(_txs[3]), 'assets/images/orange_money.png');
    expect(txLogo({'description': 'Glo 1GB'}), DPAssets.glo);
    expect(txLogo({'description': 'Global top-up'}), isNull);
  });

  testWidgets('history rows and support banner', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      for (final p in ['assets/images/support_agent.png', DPAssets.dstv, DPAssets.mtn, 'assets/images/orange_money.png', DPAssets.mark]) {
        precacheImage(AssetImage(p), c);
      }
      return const SizedBox();
    })));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    var tapped = false;
    await snap(
      tester,
      'tx_logos_support',
      () => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DPBrandPanel(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(children: [for (final t in _txs) TransactionRow(tx: t)]),
          ),
          const SizedBox(height: 20),
          SupportBanner(onTap: () => tapped = true),
        ],
      ),
      size: const Size(390, 844),
    );
    await tester.ensureVisible(find.byType(SupportBanner));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(SupportBanner), warnIfMissed: false);
    expect(tapped, isTrue);
  });
}
