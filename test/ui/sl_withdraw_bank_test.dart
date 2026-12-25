// Sierra Leone Withdraw: mobile money tiles (with QMoney) and a Bank
// account option that sends accountType "bank" to the quote.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:dalabapay/core/api/api.dart';
import 'package:dalabapay/core/api/session.dart';
import 'package:dalabapay/presentation/screens/sierra_leone/sl_withdraw_screen.dart';
import 'package:dalabapay/ui/ui.dart';

import 'screenshot_helpers.dart';

http.Response _ok(Object data) => http.Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': data})), 200, headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  setUpAll(loadTestFonts);

  testWidgets('withdraw to mobile money or a bank', (tester) async {
    final asked = <String, Map<String, dynamic>>{};
    api.useClient(MockClient((req) async {
      final p = req.url.path;
      if (p == '/api/payouts/banks') {
        return req.url.queryParameters['type'] == 'bank'
            ? _ok([{'code': 'slb001', 'name': 'Sierra Leone Commercial Bank'}, {'code': 'slb002', 'name': 'Rokel Commercial Bank'}])
            : _ok([{'code': 'm17', 'name': 'Orange Money'}, {'code': 'm18', 'name': 'Afrimoney'}, {'code': 'm13', 'name': 'QMoney'}]);
      }
      if (p == '/api/payouts/lookup') {
        final b = jsonDecode(req.body) as Map<String, dynamic>;
        if (b['accountNumber'] == '076000000') {
          return _ok({'accountName': null, 'verified': false, 'notFound': true, 'message': "This number isn't registered on Orange Money. Enter a correct number."});
        }
        return b['bankCode'] == 'm17' ? _ok({'accountName': 'FATMATA SESAY', 'verified': true}) : _ok({'accountName': null, 'verified': false});
      }
      if (p == '/api/payouts/fee') {
        asked['fee'] = jsonDecode(req.body) as Map<String, dynamic>;
        return _ok({'total': 105, 'dalabapayFee': 5});
      }
      if (p == '/api/payouts/quote') {
        asked['quote'] = jsonDecode(req.body) as Map<String, dynamic>;
        return _ok({'quoteToken': 'q1', 'charge': 105, 'breakdown': {'dalabapayFee': 5}});
      }
      return _ok({});
    }), token: 't');
    Session.instance.value = AppUser({'id': 'u', 'fullName': 'Fatmata Sesay', 'country': 'SL', 'currency': 'SLE', 'balance': 500, 'phone': '+23276123456', 'pinSet': true});

    await snap(tester, 'sl_withdraw_momo', () => const SlWithdrawScreen(), size: const Size(390, 1200));
    expect(find.text('QMoney'), findsOneWidget);
    expect(find.text('Bank account'), findsOneWidget);

    // Mobile money: the holder's name shows; a wrong number is flagged.
    await tester.tap(find.byKey(const ValueKey('withdraw-m17')));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('FATMATA SESAY'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '076000000');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Enter a correct number'), findsOneWidget);
    expect(find.text('FATMATA SESAY'), findsNothing);

    await tester.tap(find.text('Bank account'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your bank'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('withdraw-bank')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rokel Commercial Bank').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '0123456789');
    await tester.enterText(find.byType(TextField).at(2), '100');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(asked['fee']?['accountType'], 'bank');
    await tester.ensureVisible(find.widgetWithText(DPButton, 'Withdraw'));
    await tester.tap(find.widgetWithText(DPButton, 'Withdraw'));
    await tester.pumpAndSettle();
    expect(asked['quote'], containsPair('accountType', 'bank'));
    expect(asked['quote'], containsPair('bankCode', 'slb002'));
    expect(asked['quote'], containsPair('accountNumber', '0123456789'));
    expect(asked['quote'], containsPair('accountName', 'Fatmata Sesay'));
  });
}
