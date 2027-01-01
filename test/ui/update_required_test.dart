// Forced updates: an app older than the server's minimum opens the Update
// screen; the Admin page sets the minimum.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:dalabapay/core/api/api.dart';
import 'package:dalabapay/core/api/session.dart';
import 'package:dalabapay/core/app_update.dart';
import 'package:dalabapay/presentation/screens/admin/admin_app_version_page.dart';
import 'package:dalabapay/presentation/screens/update_required_screen.dart';

import 'screenshot_helpers.dart';

http.Response _ok(Object? data) => http.Response(jsonEncode({'success': true, 'data': data}), 200, headers: {'content-type': 'application/json'});

void main() {
  setUpAll(loadTestFonts);

  test('version compare', () {
    expect(AppUpdate.compare('1.5.0', '1.5.1'), -1);
    expect(AppUpdate.compare('1.10.0', '1.9.0'), 1);
    expect(AppUpdate.compare('1.5.1', '1.5.1'), 0);
  });

  test('required() compares with the server minimum; a 426 also counts', () async {
    AppUpdate.version = '1.5.0';
    api.useClient(MockClient((req) async => _ok({'minVersion': '1.5.1', 'androidUrl': 'https://play.google.com/x', 'message': 'Please update.'})), token: 't');
    expect(await AppUpdate.required(), isTrue);
    expect(AppUpdate.message, 'Please update.');
    AppUpdate.version = '1.5.1';
    expect(await AppUpdate.required(), isFalse);
    api.useClient(MockClient((req) async => http.Response(jsonEncode({'success': false, 'code': 'UPDATE_REQUIRED', 'message': 'Update'}), 426)), token: 't');
    expect(await AppUpdate.required(), isTrue);
    api.useClient(MockClient((req) async => _ok({'minVersion': null})), token: 't');
    expect(await AppUpdate.required(), isFalse);
  });

  testWidgets('Update screen', (tester) async {
    AppUpdate.version = '1.5.0';
    await snap(tester, 'update_required', () => const UpdateRequiredScreen());
    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('Update now'), findsOneWidget);
  });

  testWidgets('Admin → App version', (tester) async {
    api.useClient(MockClient((req) async => _ok({'app': {'minVersion': '1.5.1', 'blockOldApps': true, 'message': 'Please update.', 'androidUrl': AppUpdate.defaultStoreUrl}})), token: 't');
    Session.instance.value = AppUser({'id': 'a', 'fullName': 'Admin', 'country': 'NG', 'role': 'super', 'isAdmin': true, 'permissions': ['settings:read', 'settings:write']});
    await snap(tester, 'admin_app_version', () => const AdminAppVersionPage(), size: const Size(390, 1000));
    expect(find.byKey(const ValueKey('min-version')), findsOneWidget);
    expect(find.text('1.5.1'), findsOneWidget);
  });
}
