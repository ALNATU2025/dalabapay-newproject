// Login screen, light frosted glass over a photo (phone and website).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dalabapay/presentation/screens/auth/login_screen.dart';

import 'screenshot_helpers.dart';

Future<void> _preload(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  final ctx = tester.element(find.byType(SizedBox));
  await tester.runAsync(() => precacheImage(const AssetImage('assets/images/banner_wow.jpg'), ctx));
}

void main() {
  setUpAll(loadTestFonts);

  testWidgets('login (phone)', (tester) async {
    await _preload(tester);
    await snap(tester, 'login_phone', () => const LoginScreen(), size: const Size(390, 844));
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
  });

  testWidgets('login (website)', (tester) async {
    await _preload(tester);
    await snap(tester, 'login_desktop', () => const LoginScreen(), size: const Size(1366, 820));
    expect(find.textContaining('Pay bills, add money'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });
}
