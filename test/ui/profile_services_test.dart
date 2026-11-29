// New service tiles and profile pieces.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dalabapay/ui/ui.dart';

import 'screenshot_helpers.dart';

Widget _grid() => ListView(
      padding: const EdgeInsets.all(20),
      children: [
        DPServiceGrid(tiles: [
          DPServiceTile(icon: DPIcons.smartphone, label: 'Airtime', onTap: () {}),
          DPServiceTile(icon: DPIcons.wifi, label: 'Data', onTap: () {}),
          DPServiceTile(icon: DPIcons.bolt, label: 'Electricity', onTap: () {}, tag: 'New'),
          DPServiceTile(icon: DPIcons.tv, label: 'Cable TV', onTap: () {}),
          DPServiceTile(icon: DPIcons.globe, label: 'International Airtime', onTap: () {}),
          DPServiceTile(icon: DPIcons.receipt, label: 'Pay Bills', onTap: () {}),
          DPServiceTile(icon: DPIcons.sparkle, label: 'Earnings', onTap: () {}),
          const DPServiceTile(icon: DPIcons.card, label: 'Dollar Card', disabled: true),
        ]),
        const SizedBox(height: 20),
        DPBrandPanel(
          child: Column(children: [
            DPSummaryRow('Reference', 'DP2611290812A1'),
            DPSummaryRow('Total', '₦1,000.00', strong: true),
          ]),
        ),
      ],
    );

void main() {
  setUpAll(loadTestFonts);
  for (final dark in [false, true]) {
    testWidgets('service tiles ${dark ? 'dark' : 'light'}', (tester) async {
      await snap(tester, 'service_tiles', _grid, size: const Size(390, 700), dark: dark);
      expect(find.text('Electricity'), findsOneWidget);
    });
  }
}
