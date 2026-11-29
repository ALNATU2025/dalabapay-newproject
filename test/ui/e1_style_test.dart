// E1 look (Sierra Leone first): wallet card, service banner and button.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dalabapay/presentation/widgets/wallet_stack_card.dart';
import 'package:dalabapay/ui/ui.dart';

import 'screenshot_helpers.dart';

void main() {
  setUpAll(loadTestFonts);
  tearDown(() => DPStyle.e1 = false);

  testWidgets('E1 wallet card, banner and button', (tester) async {
    DPStyle.e1 = true;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      precacheImage(const AssetImage('assets/images/dalabapay_logo_white.png'), c);
      precacheImage(const AssetImage('assets/images/logo_mark.png'), c);
      return const SizedBox();
    })));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    var tapped = '';
    await snap(
      tester,
      'e1_style',
      () => Scaffold(
        backgroundColor: const Color(0xFFF2F5FB),
        body: Stack(children: [
          const Positioned.fill(child: E2Backdrop(light: true)),
          ListView(
          padding: const EdgeInsets.fromLTRB(18, 40, 18, 18),
          children: [
            WalletStackCard(
              neon: true,
              balance: 1250.50,
              earnings: 12.40,
              visible: true,
              onToggleVisible: () {},
              onEarnings: () => tapped = 'earnings',
              onHistory: () => tapped = 'history',
              pills: [
                WalletPill('Add Money', const Color(0xFF10B981), () => tapped = 'add'),
                WalletPill('Withdraw', const Color(0xFF3B82F6), () => tapped = 'withdraw'),
                WalletPill('Send', const Color(0xFF8B5CF6), () => tapped = 'send'),
              ],
            ),
            const SizedBox(height: 40),
            const DPServiceBanner(
              title: 'Pay, renew or activate in seconds.',
              subtitle: 'DStv, GOtv and StarTimes, paid in Leones.',
              icon: DPIcons.tv,
              tag: 'Cable TV',
            ),
            const SizedBox(height: 24),
            DPButton(label: 'Continue', icon: DPIcons.forward, onPressed: () {}),
            const SizedBox(height: 12),
            const DPButton(label: 'Disabled', onPressed: null),
          ],
        ),
        ]),
      ),
      size: const Size(390, 844),
    );
    expect(find.text('Wallet Balance'), findsOneWidget);
    await tester.tap(find.text('Withdraw'));
    expect(tapped, 'withdraw');
    await tester.tap(find.textContaining('Earnings'));
    expect(tapped, 'earnings');
    await tester.tap(find.byTooltip('Transaction history').evaluate().isEmpty ? find.byIcon(Icons.history_rounded) : find.byTooltip('Transaction history'));
    expect(tapped, 'history');
  });

  testWidgets('E2 dark dashboard pieces', (tester) async {
    DPStyle.e1 = true;
    DP.isDark = true;
    addTearDown(() => DP.isDark = false);
    await snap(
      tester,
      'e2_dark',
      () => Scaffold(
        backgroundColor: const Color(0xFF03060F),
        body: Stack(
          children: [
            const Positioned.fill(child: E2Backdrop()),
            ListView(
              padding: const EdgeInsets.fromLTRB(18, 40, 18, 18),
              children: [
                WalletStackCard(
                  neon: true,
                  balance: 1250.50,
                  earnings: 12.40,
                  visible: true,
                  onToggleVisible: () {},
                  onEarnings: () {},
                  onHistory: () {},
                  pills: [
                    WalletPill('Add Money', const Color(0xFF10B981), () {}),
                    WalletPill('Withdraw', const Color(0xFF3B82F6), () {}),
                    WalletPill('Send', const Color(0xFF8B5CF6), () {}),
                  ],
                ),
                const SizedBox(height: 30),
                const DPServiceBanner(
                  title: 'Pay, renew or activate in seconds.',
                  subtitle: 'DStv, GOtv and StarTimes, paid in Leones.',
                  icon: DPIcons.tv,
                  tag: 'Cable TV',
                ),
              ],
            ),
          ],
        ),
      ),
      size: const Size(390, 844),
    );
    expect(find.textContaining('Earnings'), findsOneWidget);
  });
}
