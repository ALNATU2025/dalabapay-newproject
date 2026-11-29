// Privacy Policy and Terms pages.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dalabapay/core/legal.dart';
import 'package:dalabapay/presentation/screens/legal/legal_screen.dart';

import 'screenshot_helpers.dart';

void main() {
  setUpAll(loadTestFonts);
  testWidgets('privacy policy', (tester) async {
    await snap(tester, 'privacy', () => const LegalScreen(doc: kPrivacyPolicy), size: const Size(390, 844));
    expect(find.text('Privacy Policy'), findsWidgets);
    expect(find.text('1. Information we collect'), findsOneWidget);
  });
  testWidgets('terms', (tester) async {
    await snap(tester, 'terms', () => const LegalScreen(doc: kTermsAndConditions), size: const Size(390, 844));
    expect(find.text('Terms & Conditions'), findsWidgets);
  });
}
