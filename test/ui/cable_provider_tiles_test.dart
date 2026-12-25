// Cable TV: providers as logo tiles, three to a row. Sierra Leone never
// shows GOtv, even when the provider's list has it.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:dalabapay/core/api/api.dart';
import 'package:dalabapay/core/api/session.dart';
import 'package:dalabapay/presentation/screens/cabletv/cabletv_screen.dart';
import 'package:dalabapay/presentation/screens/sierra_leone/sl_cable_screen.dart';
import 'package:dalabapay/presentation/widgets/provider_tiles.dart';

import 'screenshot_helpers.dart';

http.Response _ok(Object data) => http.Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': data})), 200, headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  setUpAll(loadTestFonts);
  final providers = [
    {'id': 'dstv', 'name': 'DStv'},
    {'id': 'gotv', 'name': 'GOtv'},
    {'id': 'startimes', 'name': 'StarTimes'},
  ];
  setUp(() {
    api.useClient(MockClient((req) async {
      final p = req.url.path;
      if (p.endsWith('/cable/providers')) return _ok(providers);
      if (p.endsWith('/cable/plans')) return _ok([]);
      if (p == '/api/services/sl/status') return _ok({'connected': true});
      return _ok({});
    }), token: 't');
  });

  testWidgets('Nigeria: DStv, GOtv and StarTimes tiles', (tester) async {
    Session.instance.value = AppUser({'id': 'u', 'fullName': 'Ade Bello', 'country': 'NG', 'currency': 'NGN', 'balance': 5000, 'pinSet': true});
    await snap(tester, 'cable_tiles_ng', () => const CableTvScreen());
    expect(find.byType(ProviderTile), findsNWidgets(3));
    await tester.tap(find.byKey(const ValueKey('cable-GOtv')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
  });

  testWidgets('Sierra Leone: no GOtv', (tester) async {
    Session.instance.value = AppUser({'id': 'u', 'fullName': 'Fatmata Sesay', 'country': 'SL', 'currency': 'SLE', 'balance': 500, 'pinSet': true});
    await snap(tester, 'cable_tiles_sl', () => const SlCableScreen(), dark: true);
    expect(find.byType(ProviderTile), findsNWidgets(2));
    expect(find.text('GOtv'), findsNothing);
    expect(find.text('StarTimes'), findsOneWidget);
  });
}
