// The splash must fill the whole phone width (it was seen on the left ~70%
// of the screen on real phones). Drawn through the real app shell.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:dalabapay/core/api/api.dart';
import 'package:dalabapay/main.dart';
import 'package:dalabapay/presentation/screens/splash/splash_screen.dart';

import 'screenshot_helpers.dart';

void main() {
  setUpAll(loadTestFonts);

  testWidgets('splash fills the phone width', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/local_auth'), (_) async => false);
    api.useClient(MockClient((_) async => http.Response('{"success":false}', 401)));
    // A common Android phone: 1080 × 2340 px at 2.625.
    tester.view.devicePixelRatio = 2.625;
    tester.view.physicalSize = const Size(1080, 2340);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const DalabapayApp());
    final shots = [300, 700, 1200];
    var last = 0;
    for (final ms in shots) {
      await tester.pump(Duration(milliseconds: ms - last));
      last = ms;
      final splash = find.byType(SplashScreen);
      expect(splash, findsOneWidget);
      final box = tester.getRect(find.descendant(of: splash, matching: find.byType(Scaffold)).first);
      // ignore: avoid_print
      print('splash scaffold at ${ms}ms: $box (screen 411.4 wide)');
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('screenshots/splash_${ms}ms.png'));
    }
    final box = tester.getRect(find.descendant(of: find.byType(SplashScreen), matching: find.byType(Scaffold)).first);
    expect(box.width, closeTo(1080 / 2.625, 1));
    expect(box.left, closeTo(0, 1));
    // Let the splash finish and hand over before the test ends.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  });
}
