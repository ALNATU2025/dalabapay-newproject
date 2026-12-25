// Offers (Admin → Offers) on the Nigerian Airtime, Data, Cable TV, Send
// money and Add money screens, the Home pop-up with no box behind it, and
// the Admin Offers page. Screenshots go to test/ui/screenshots.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:dalabapay/core/api/api.dart';
import 'package:dalabapay/core/api/session.dart';
import 'package:dalabapay/presentation/screens/admin/admin_offers_page.dart';
import 'package:dalabapay/presentation/screens/airtime/airtime_screen.dart';
import 'package:dalabapay/presentation/screens/cabletv/cabletv_screen.dart';
import 'package:dalabapay/presentation/screens/internet/internet_screen.dart';
import 'package:dalabapay/presentation/screens/wallet/send_money_screen.dart';
import 'package:dalabapay/presentation/screens/wallet/wallet_screen.dart';
import 'package:dalabapay/presentation/widgets/offers.dart';

import 'screenshot_helpers.dart';

http.Response _ok(Object? data) => http.Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': data})), 200, headers: {'content-type': 'application/json; charset=utf-8'});

final _offers = {
  'strips': {
    'airtime': {'text': 'Top up 2 different numbers today — get ₦20 bonus', 'route': ''},
    'data': {'text': 'Buy data for 2 numbers today — get 100MB free', 'route': ''},
    'cable': {'text': 'No service fee on DStv & GOtv until 31 Dec', 'route': ''},
    'send': {'text': 'Send to any Dalabapay user free, every day', 'route': ''},
    'addMoney': {'text': 'Add ₦5,000 or more today — get ₦50 bonus', 'route': ''},
  },
  'banners': [
    {'id': 'b1', 'title': 'Weekend data deals: up to 20% off', 'subtitle': 'Offer', 'cta': 'Buy data', 'route': '', 'tone': 'navy', 'icon': 'percent', 'screens': ['airtime', 'send']},
    {'id': 'b2', 'title': 'Invite a friend, both get ₦500', 'subtitle': 'Refer & earn', 'cta': 'Invite now', 'route': '', 'tone': 'purple', 'icon': 'gift', 'screens': ['data', 'addMoney', 'airtime']},
    {'id': 'b3', 'title': 'Renew 3 months, pay no service fee', 'subtitle': 'TV offer', 'cta': 'See packages', 'route': '', 'tone': 'blue', 'icon': 'tv', 'screens': ['cable']},
  ],
  'popup': {'id': 'p1', 'active': true, 'title': 'No service fee on Cable TV', 'message': 'Renew DStv or GOtv on Dalabapay before 31 December and pay just the package price.', 'buttonLabel': 'Renew now', 'route': '', 'icon': 'tv', 'imageId': null},
};

final _plans = [
  {'code': 'm1', 'name': 'MTN 110MB - 1 day', 'amount': 100, 'validity': '1 day'},
  {'code': 'm2', 'name': 'MTN 1GB - 1 day', 'amount': 500, 'validity': '1 day'},
  {'code': 'm3', 'name': 'MTN 2GB - 2 days', 'amount': 750, 'validity': '2 days'},
  {'code': 'm4', 'name': 'MTN 3.5GB - 7 days', 'amount': 1500, 'validity': '7 days'},
  {'code': 'm5', 'name': 'MTN 11GB - 7 days', 'amount': 3500, 'validity': '7 days'},
  {'code': 'm6', 'name': 'MTN 20GB - 30 days', 'amount': 7500, 'validity': '30 days'},
];

void main() {
  setUpAll(loadTestFonts);
  setUp(() {
    Offers.instance.reset();
    api.useClient(MockClient((req) async {
      final p = req.url.path;
      if (p == '/api/offers') return _ok(_offers);
      if (p == '/api/admin/offers') {
        if (req.method == 'PUT') return _ok(jsonDecode(req.body));
        return _ok({..._offers, 'popup': {..._offers['popup'] as Map, 'endsAt': null}});
      }
      if (p == '/api/services/networks') {
        return _ok([
          {'id': 'mtn', 'name': 'MTN'}, {'id': 'airtel', 'name': 'Airtel'}, {'id': 'glo', 'name': 'Glo'}, {'id': '9mobile', 'name': '9mobile'},
        ]);
      }
      if (p == '/api/services/data/plans') return _ok(_plans);
      if (p.endsWith('/cable/providers')) return _ok([{'id': 'dstv', 'name': 'DStv'}, {'id': 'gotv', 'name': 'GOtv'}, {'id': 'startimes', 'name': 'StarTimes'}]);
      if (p.endsWith('/cable/plans')) return _ok([]);
      if (p == '/api/transactions') {
        return req.url.queryParameters['type'] == 'transfer_out'
            ? _ok({'items': [
                {'id': 't1', 'recipient': '08031112222', 'description': 'Sent to Aminata Kamara', 'metadata': {'recipientName': 'Aminata Kamara'}},
                {'id': 't2', 'recipient': '08053334444', 'description': 'Sent to Mohammed Bello', 'metadata': {'recipientName': 'Mohammed Bello'}},
                {'id': 't3', 'recipient': '08065556666', 'description': 'Sent to Fatima Sani', 'metadata': {'recipientName': 'Fatima Sani'}},
              ]})
            : _ok({'items': []});
      }
      if (p == '/api/wallet/transfer/lookup') return _ok({'fullName': 'Aminata Kamara'});
      if (p == '/api/wallet') return _ok({'balance': 142020, 'manualBank': {'bankName': 'Moniepoint', 'accountNumber': '5012345678'}, 'minFunding': 100, 'maxFunding': 1000000});
      if (p == '/api/wallet/fund/bank/open') return _ok({'topUp': null});
      return _ok({});
    }), token: 't');
    Session.instance.value = AppUser({
      'id': 'u', 'fullName': 'Alusine Kamara', 'country': 'NG', 'currency': 'NGN', 'balance': 142020, 'phone': '08034567890', 'pinSet': true,
      'role': 'super', 'isAdmin': true, 'permissions': ['settings:read', 'settings:write'],
    });
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  testWidgets('Airtime: offer line, amount tiles, banners, pay bar', (tester) async {
    await snap(tester, 'offers_airtime', () => const AirtimeScreen(), size: const Size(390, 1300));
    expect(find.textContaining('get ₦20 bonus'), findsOneWidget);
    expect(find.text('Popular'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('amount-1000')));
    await settle(tester);
    expect(tester.widget<Text>(find.byKey(const ValueKey('paybar-total'))).data, contains('1,000'));
    expect(find.byKey(const ValueKey('banner-b1')), findsOneWidget);
  });

  testWidgets('Data: best value, plan tiles, banner', (tester) async {
    await snap(tester, 'offers_data', () => const InternetScreen(), size: const Size(390, 1400));
    expect(find.byKey(const ValueKey('best-value')), findsOneWidget);
    expect(find.text('20GB'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('plan-m2')));
    await settle(tester);
    expect(tester.widget<Text>(find.byKey(const ValueKey('paybar-total'))).data, contains('500'));
  });

  testWidgets('Cable TV keeps its layout and shows the offer line and banner', (tester) async {
    await snap(tester, 'offers_cable', () => const CableTvScreen(), size: const Size(390, 1100));
    expect(find.byKey(const ValueKey('offer-strip-cable')), findsOneWidget);
    expect(find.byKey(const ValueKey('banner-b3')), findsOneWidget);
    expect(find.text('Pay, renew or activate your subscription in seconds.'), findsOneWidget);
  });

  testWidgets('Send money: Dalabapay users only, recent people, banner', (tester) async {
    await snap(tester, 'offers_send', () => const SendMoneyScreen(), size: const Size(390, 1300));
    expect(find.text('Free and instant'), findsOneWidget);
    expect(find.text('Aminata'), findsOneWidget);
    expect(find.textContaining('coming soon'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('recent-08031112222')));
    await settle(tester);
    expect(find.text('AMINATA KAMARA'), findsOneWidget);
  });

  testWidgets('Add money: balance, steps, banners', (tester) async {
    await snap(tester, 'offers_add_money', () => const WalletTopUpScreen(), size: const Size(390, 1400));
    expect(find.byKey(const ValueKey('add-money-hero')), findsOneWidget);
    expect(find.text('We confirm'), findsOneWidget);
    expect(find.byKey(const ValueKey('banner-b2')), findsOneWidget);
  });

  testWidgets('Pop-up: icon and words floating, no box behind', (tester) async {
    await snap(
      tester,
      'offers_popup',
      () => Stack(children: [
        const ColoredBox(color: Colors.black54, child: SizedBox.expand()),
        PromoPopupView(_offers['popup'] as Map<String, dynamic>),
      ]),
    );
    expect(find.byKey(const ValueKey('promo-popup')), findsOneWidget);
    expect(find.text('Renew now'), findsOneWidget);
    expect(find.text('No service fee on Cable TV'), findsOneWidget);
  });

  testWidgets('Admin Offers page', (tester) async {
    await snap(tester, 'offers_admin', () => const AdminOffersPage(), size: const Size(390, 2600));
    expect(find.byKey(const ValueKey('offers-popup')), findsOneWidget);
    expect(find.text('Weekend data deals: up to 20% off'), findsOneWidget);
  });
}
