// The Dalabapay logo loader: page loader, inline loader and button loader.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dalabapay/presentation/widgets/async_view.dart';
import 'package:dalabapay/ui/ui.dart';

import 'screenshot_helpers.dart';

const _layers = [
  'assets/images/logo_mark_top.png',
  'assets/images/logo_mark_mid.png',
  'assets/images/logo_mark_bot.png',
];

Widget _gallery() => ListView(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
      children: [
        const DPLoading(),
        const SizedBox(height: 24),
        const Row(children: [
          SizedBox(width: 22, height: 22, child: DPLogoLoader(size: 24, ring: false)),
          SizedBox(width: 10),
          Text('Waiting for your payment…'),
        ]),
        const SizedBox(height: 24),
        DPButton(label: 'Pay', loading: true, onPressed: () {}),
        const SizedBox(height: 24),
        const Center(child: DPLogoLoader(size: 120)),
      ],
    );

void main() {
  setUpAll(loadTestFonts);

  testWidgets('logo loader', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: _gallery())));
    final ctx = tester.element(find.byType(ListView));
    await tester.runAsync(() async {
      for (final p in _layers) {
        await precacheImage(AssetImage(p), ctx);
      }
    });
    await snap(tester, 'logo_loader', () => Scaffold(backgroundColor: DP.bg, body: _gallery()), size: const Size(390, 700));
    expect(find.byType(DPLogoLoader), findsNWidgets(4));
    expect(find.bySemanticsLabel('Loading'), findsWidgets);
  });
}
