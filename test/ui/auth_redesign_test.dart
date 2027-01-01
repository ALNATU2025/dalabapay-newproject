// Redesigned onboarding and PIN unlock screens.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dalabapay/presentation/screens/onboarding/onboarding_screen.dart';
import 'package:dalabapay/ui/ui.dart';

import 'screenshot_helpers.dart';

Future<void> _precache(WidgetTester tester, List<String> paths) async {
  await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
    for (final p in paths) {
      precacheImage(AssetImage(p), c);
    }
    return const SizedBox();
  })));
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
}

void main() {
  setUpAll(loadTestFonts);

  testWidgets('onboarding', (tester) async {
    await _precache(tester, ['assets/images/onboarding_tv.jpg', 'assets/images/onboarding_data.jpg', 'assets/images/onboarding_rewards.jpg']);
    await snap(tester, 'onboarding', () => const OnboardingScreen(), size: const Size(390, 844));
    expect(find.text('Never miss'), findsOneWidget);
    expect(find.text('a family moment'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    for (final n in ['onboarding_2', 'onboarding_3']) {
      await tester.drag(find.byKey(const ValueKey('onboarding-pages')), const Offset(-400, 0));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('screenshots/$n.png'));
    }
    expect(find.text('earn as you pay'), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('pin unlock ${dark ? 'dark' : 'light'}', (tester) async {
      await _precache(tester, ['assets/images/logo_wordmark.png', 'assets/images/logo_wordmark_light.png']);
      var typed = '';
      await snap(
        tester,
        'pin_unlock',
        () => DPPinLayout(
          name: 'Amaka Obi',
          title: 'Amaka',
          subtitle: 'Touch the fingerprint or enter your PIN',
          notice: 'Your session has ended',
          filled: 3,
          error: '',
          checking: false,
          onDigit: (d) => typed += d,
          onBackspace: () {},
          onBiometric: () {},
          footer: [DPTextLink(label: 'Forgot PIN?', color: DP.green, onTap: () {})],
        ),
        size: const Size(390, 844),
        dark: dark,
      );
      await tester.tap(find.bySemanticsLabel('7'));
      expect(typed, '7');
      expect(find.bySemanticsLabel('Use fingerprint or face'), findsOneWidget);
    });
  }
}
