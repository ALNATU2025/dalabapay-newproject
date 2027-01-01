// New History, Notifications and Admin overview screens, drawn against a
// fake API, in light and dark mode. Screenshots go to test/ui/screenshots.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:dalabapay/core/api/api.dart';
import 'package:dalabapay/core/api/session.dart';
import 'package:dalabapay/presentation/screens/admin/admin_dashboard_screen.dart';
import 'package:dalabapay/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:dalabapay/presentation/screens/notifications/notifications_screen.dart';
import 'package:dalabapay/presentation/screens/transactions/transactions_screen.dart';
import 'package:dalabapay/ui/ui.dart';

import 'screenshot_helpers.dart';

final _now = DateTime.now();
String _ago({int days = 0, int hours = 0}) =>
    DateTime(_now.year, _now.month, _now.day, 9, 41).subtract(Duration(days: days, hours: hours)).toUtc().toIso8601String();

final _me = {
  'id': 'u1',
  'fullName': 'Abubakar Kamara',
  'email': 'a@example.com',
  'role': 'super',
  'isAdmin': true,
  'pinSet': true,
  'country': 'NG',
  'currency': 'NGN',
  'balance': 148250,
  'permissions': [
    'dashboard:read', 'users:read', 'transactions:read', 'transactions:status', 'alerts:read',
    'notifications:send', 'settings:read', 'commission:read', 'limits:read', 'wallet:fund', 'disputes:manage',
  ],
};

final _txns = [
  {'id': 't1', 'type': 'cable', 'direction': 'debit', 'status': 'success', 'amount': 42000, 'currency': 'NGN', 'description': 'DStv Compact · 2 months', 'recipient': '7012345689', 'reference': 'DP1', 'createdAt': _ago(), 'metadata': {'provider': 'dstv'}},
  {'id': 't2', 'type': 'airtime', 'direction': 'debit', 'status': 'pending', 'amount': 1500, 'currency': 'NGN', 'description': 'MTN airtime', 'recipient': '08031234521', 'reference': 'DP2', 'createdAt': _ago(hours: 1), 'metadata': {'network': 'mtn'}},
  {'id': 't3', 'type': 'wallet_funding', 'direction': 'credit', 'status': 'success', 'amount': 50000, 'currency': 'NGN', 'description': 'Bank transfer in', 'recipient': '', 'reference': 'DP3', 'createdAt': _ago(days: 1), 'metadata': {'method': 'bank_transfer'}},
  {'id': 't4', 'type': 'data', 'direction': 'debit', 'status': 'failed', 'amount': 1250, 'currency': 'NGN', 'description': 'Glo data 2GB', 'recipient': '08051234567', 'reference': 'DP4', 'createdAt': _ago(days: 1, hours: 4), 'metadata': {'network': 'glo'}},
  {'id': 't5', 'type': 'electricity', 'direction': 'debit', 'status': 'success', 'amount': 10000, 'currency': 'NGN', 'description': 'Ikeja Electric prepaid', 'recipient': '45012345678', 'reference': 'DP5', 'createdAt': _ago(days: 3), 'metadata': {}},
];

final _summary = {
  'period': '30d', 'unit': 'day', 'currency': 'NGN', 'to': _ago(),
  'moneyIn': 215000, 'moneyOut': 166750, 'net': 48250, 'commissionEarned': 820,
  'previous': {'moneyIn': 180000, 'moneyOut': 150000},
  'counts': {'total': 24, 'success': 21, 'pending': 1, 'failed': 2},
  'categories': [
    {'key': 'cable', 'label': 'Cable TV', 'amount': 76700, 'count': 3, 'share': 46},
    {'key': 'airtime', 'label': 'Airtime', 'amount': 36685, 'count': 9, 'share': 22},
    {'key': 'data', 'label': 'Data', 'amount': 30015, 'count': 8, 'share': 18},
  ],
  'series': [for (var i = 0; i < 30; i++) {'date': '2026-12-${(i % 28 + 1).toString().padLeft(2, '0')}', 'in': 0, 'out': 1000 * (i % 5)}],
};

final _notifications = [
  {'id': 'n1', 'title': 'DStv payment successful', 'body': 'DStv Compact, 2 months, ₦42,000. Smartcard 70123•••89.', 'kind': 'payment', 'read': false, 'data': {'transactionId': 't1'}, 'createdAt': _ago()},
  {'id': 'n2', 'title': 'New device sign-in', 'body': 'Your account was signed in on Tecno Spark 20. If this wasn\'t you, change your password and PIN now.', 'kind': 'security', 'read': false, 'data': {'event': 'new_device'}, 'createdAt': _ago(hours: 1)},
  {'id': 'n3', 'title': '3% back on data this weekend', 'body': 'MTN, Airtel, Glo and 9mobile. Ends Sunday.', 'kind': 'promo', 'read': false, 'data': {}, 'createdAt': _ago(hours: 2)},
  {'id': 'n4', 'title': 'Wallet funded', 'body': '₦50,000 from Abubakar K. via bank transfer.', 'kind': 'wallet', 'read': true, 'data': {'transactionId': 't3'}, 'createdAt': _ago(days: 1)},
  {'id': 'n5', 'title': 'PIN changed', 'body': 'Your payment PIN was changed.', 'kind': 'security', 'read': true, 'data': {}, 'createdAt': _ago(days: 1, hours: 3)},
];

final _dashboard = {
  'currency': 'NGN', 'revenue': 96400, 'revenueChange': 8.2, 'volume': 4820000, 'volumeChange': 12,
  'totalUsers': 3210, 'newUsers': 86, 'transactions': 1284, 'pending': 3,
  'volume7d': [for (final v in [2.4, 3.1, 2.8, 3.5, 3.3, 4.1, 4.8]) {'value': v * 1000000}],
  'users7d': [for (final v in [40, 52, 61, 48, 70, 66, 86]) {'value': v}],
  'recentTransactions': [
    {'id': 'r1', 'reference': 'DP7781', 'user': {'id': 'u2', 'fullName': 'Fatmata Sesay'}, 'type': 'cable', 'amount': 42000, 'fee': 0, 'status': 'success', 'direction': 'debit', 'currency': 'NGN', 'createdAt': _ago()},
    {'id': 'r2', 'reference': 'DP7780', 'user': {'id': 'u3', 'fullName': 'Chidi Eze'}, 'type': 'wallet_funding', 'amount': 50000, 'fee': 0, 'status': 'pending', 'direction': 'credit', 'currency': 'NGN', 'createdAt': _ago(hours: 1)},
  ],
};

http.Response _ok(Object data) => http.Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': data})), 200, headers: {'content-type': 'application/json; charset=utf-8'});

Map<String, dynamic>? _homeUser;

MockClient _fakeApi() => MockClient((req) async {
      final p = req.url.path;
      final q = req.url.queryParameters;
      if (p == '/api/me/home') return _ok({'user': _homeUser ?? _me, 'recentTransactions': _txns, 'unreadNotifications': 2});
      if (p == '/api/me' || p.startsWith('/api/me/')) return _ok(_me);
      if (p == '/api/transactions/summary') return _ok(_summary);
      if (p == '/api/transactions') {
        var items = _txns;
        if (q['direction'] != null) items = items.where((t) => t['direction'] == q['direction']).toList();
        if (q['status'] != null) items = items.where((t) => t['status'] == q['status']).toList();
        return _ok({'items': items, 'page': 1, 'limit': 20, 'total': items.length, 'hasMore': false});
      }
      if (p.startsWith('/api/transactions/')) return _ok(_txns.first);
      if (p == '/api/notifications') return _ok({'items': _notifications, 'unread': 3, 'hasMore': false});
      if (p == '/api/admin/dashboard') return _ok(_dashboard);
      if (p == '/api/admin/kyc/summary') return _ok({'accountsToApprove': 2, 'upgradesToReview': 1});
      if (p == '/api/admin/funding/bank') {
        return _ok({'topUps': [{'stage': 'sent'}, {'stage': 'sent'}]});
      }
      if (p == '/api/admin/alerts') return _ok({'items': [], 'unread': 4});
      return _ok({});
    });

void main() {
  setUpAll(loadTestFonts);
  setUp(() {
    api.useClient(_fakeApi(), token: 'test');
    Session.instance.value = AppUser(Map<String, dynamic>.from(_me));
  });
  tearDown(() => DP.isDark = false);

  for (final dark in [false, true]) {
    final tag = dark ? '_dark' : '';

    testWidgets('history${dark ? ' (dark)' : ''}', (tester) async {
      await snap(tester, 'redesign_history$tag', () => const TransactionsScreen(), size: const Size(390, 1100), dark: dark);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Last 30 days'), findsOneWidget);
      expect(find.text('Money in'), findsWidgets);
      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('DStv Compact · 2 months'), findsOneWidget);
      expect(find.text('Successful'), findsWidgets);
    });

    testWidgets('notifications${dark ? ' (dark)' : ''}', (tester) async {
      await snap(tester, 'redesign_notifications$tag', () => const NotificationsScreen(), size: const Size(390, 1000), dark: dark);
      expect(find.text('Mark all read'), findsOneWidget);
      expect(find.text('View receipt'), findsWidgets);
      expect(find.text('Not me'), findsOneWidget);
      expect(find.text('OFFER'), findsOneWidget);
    });

    testWidgets('admin overview${dark ? ' (dark)' : ''}', (tester) async {
      await snap(tester, 'redesign_admin$tag', () => const AdminDashboardScreen(), size: const Size(390, 1500), dark: dark);
      expect(find.text('Control centre'), findsOneWidget);
      expect(find.text('Needs your attention'), findsOneWidget);
      expect(find.text('4 unread alerts'), findsOneWidget);
      expect(find.text('2 bank top-ups to confirm'), findsOneWidget);
    });
  }

  for (final dark in [false, true]) {
    testWidgets('side menu${dark ? ' (dark)' : ''}', (tester) async {
      Session.instance.welcomePending = false;
      await snap(tester, 'side_menu${dark ? '_dark' : ''}', () => const DashboardScreen(), size: const Size(390, 1000), dark: dark);
      final state = tester.state<ScaffoldState>(find.descendant(of: find.byType(DashboardScreen), matching: find.byType(Scaffold)).first);
      state.openDrawer();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('screenshots/side_menu${dark ? '_dark' : ''}_open.png'));
      expect(find.text('Dark mode'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
      expect(find.text('Transaction Validation'), findsOneWidget);
      // Let the dashboard's timers finish.
      Navigator.of(tester.element(find.text('Dark mode'))).pop();
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    });
  }

  for (final sl in [false, true]) {
    testWidgets('home: slideshow, mini cards, 3 recent + View all (${sl ? 'SL' : 'NG'})', (tester) async {
      Session.instance.welcomePending = false;
      _homeUser = sl ? {..._me, 'country': 'SL', 'currency': 'SLE'} : null;
      addTearDown(() => _homeUser = null);
      if (sl) Session.instance.value = AppUser(_homeUser!);
      await snap(tester, 'home_banners_${sl ? 'sl' : 'ng'}', () => const DashboardScreen(), size: const Size(390, 1900));
      expect(find.byKey(const ValueKey('home-slideshow')), findsOneWidget);
      expect(find.byKey(const ValueKey('home-mini-cards')), findsOneWidget);
      expect(find.byKey(const ValueKey('home-view-all')), findsOneWidget);
      expect(find.text(sl ? 'Fund in seconds' : 'Stay online for less'), findsOneWidget);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    });
  }

  testWidgets('middle menu button: Send in Nigeria, Withdraw in Sierra Leone', (tester) async {
    await snap(tester, 'nav_center_ng', () => const TransactionsScreen());
    expect(find.text('Send'), findsOneWidget);
    expect(find.text('Withdraw'), findsNothing);
    Session.instance.value = AppUser({..._me, 'country': 'SL', 'currency': 'SLE'});
    await snap(tester, 'nav_center_sl', () => const TransactionsScreen());
    expect(find.text('Withdraw'), findsOneWidget);
    expect(find.text('Send'), findsNothing);
  });

  testWidgets('history filters ask for money in only', (tester) async {
    final asked = <Map<String, String>>[];
    api.useClient(MockClient((req) async {
      if (req.url.path == '/api/transactions') asked.add(req.url.queryParameters);
      return _fakeApi().send(req).then(http.Response.fromStream);
    }), token: 'test');
    await tester.pumpWidget(shell(const TransactionsScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.widgetWithText(DPChip, 'Money in'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(asked.last['direction'], 'credit');
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  });
}
