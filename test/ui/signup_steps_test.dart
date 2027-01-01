// Sign-up in three steps over the "call home" photo (phone and website).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dalabapay/presentation/screens/auth/register_screen.dart';

import 'screenshot_helpers.dart';

Future<void> _preload(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  final ctx = tester.element(find.byType(SizedBox));
  await tester.runAsync(() => precacheImage(const AssetImage('assets/images/banner_call.jpg'), ctx));
}

void main() {
  setUpAll(loadTestFonts);

  testWidgets('sign-up steps (phone)', (tester) async {
    await _preload(tester);
    await snap(tester, 'signup_step1_phone', () => const RegisterScreen(), size: const Size(390, 844));
    expect(find.text('Where do you live?'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);

    // "Choose your country" opens the list of African countries.
    await tester.tap(find.byKey(const ValueKey('signup-country')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screenshots/signup_country_list.png'));
    expect(find.text('Algeria'), findsOneWidget);
    // A country Dalabapay doesn't serve yet: "not available", with Notify me.
    await tester.enterText(find.byKey(const ValueKey('country-search')), 'Ghana');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('country-GH')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('country-not-available')), findsOneWidget);
    expect(find.textContaining("isn't available in Ghana"), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('screenshots/signup_country_not_available.png'));
    // A supported country moves on to step 2 by itself.
    await tester.tap(find.byKey(const ValueKey('signup-country')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('country-search')), 'Sierra');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('country-SL')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Tell us about you'), findsOneWidget);
    expect(find.text('Step 2 of 3'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Fatmata Kamara');
    await tester.enterText(find.byType(TextField).at(1), 'fatmata@example.com');
    await tester.enterText(find.byType(TextField).at(2), '076123456');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('signup-next-1')));
    await tester.pumpAndSettle();
    expect(find.text('Secure your account'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);

    // Back goes to the previous step.
    await tester.tap(find.byTooltip('Previous step'));
    await tester.pumpAndSettle();
    expect(find.text('Tell us about you'), findsOneWidget);
  });

  testWidgets('sign-up (website)', (tester) async {
    await _preload(tester);
    await snap(tester, 'signup_step1_desktop', () => const RegisterScreen(), size: const Size(1366, 820));
    expect(find.text('Join Dalabapay'), findsOneWidget);
  });
}
