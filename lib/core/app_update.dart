// lib/core/app_update.dart
// Forced updates. The app sends its version (X-App-Version) on every
// request. At start-up it asks the server for the oldest version allowed
// (GET /api/app/version, set in Admin → Settings → App version); an older
// app, or a server answer of 426 UPDATE_REQUIRED, opens the Update screen.
// On Android the update uses Google Play's own full-screen update when Play
// offers it, otherwise the Play Store page opens.
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api/api.dart';
import 'format.dart';
import 'app_version.dart';

class AppUpdate {
  AppUpdate._();

  static const defaultStoreUrl = 'https://play.google.com/store/apps/details?id=com.dalabapay.official';

  /// This app's version, e.g. "1.5.1" (from the installed package).
  static String version = kAppVersion;

  /// Where to update, and what to say (from the server).
  static String storeUrl = defaultStoreUrl;
  static String message = 'A new version of Dalabapay is available. Please update to continue.';

  /// Reads the installed version once, at start-up.
  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      version = (await PackageInfo.fromPlatform()).version;
    } catch (_) {}
  }

  /// -1, 0 or 1 for a < b, a == b, a > b ("1.5.1" style).
  static int compare(String a, String b) {
    List<int> p(String v) => v.split('.').map((n) => int.tryParse(n) ?? 0).toList();
    final pa = p(a), pb = p(b);
    for (var i = 0; i < 3; i++) {
      final x = i < pa.length ? pa[i] : 0, y = i < pb.length ? pb[i] : 0;
      if (x != y) return x < y ? -1 : 1;
    }
    return 0;
  }

  /// True when this app is older than the minimum the server allows.
  static Future<bool> required() async {
    if (kIsWeb) return false; // the website is always the newest
    try {
      final r = asMap(await api.get('/api/app/version'));
      if (str(r['androidUrl']).isNotEmpty) storeUrl = str(r['androidUrl']);
      if (str(r['message']).isNotEmpty) message = str(r['message']);
      final min = str(r['minVersion']);
      return min.isNotEmpty && compare(version, min) < 0;
    } on ApiException catch (e) {
      return e.code == 'UPDATE_REQUIRED';
    } catch (_) {
      return false; // no connection: don't lock people out
    }
  }

  /// Starts the update: Google Play's own update screen when it offers one,
  /// otherwise the Play Store page.
  static Future<void> start() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final info = await InAppUpdate.checkForUpdate();
        if (info.updateAvailability == UpdateAvailability.updateAvailable && info.immediateUpdateAllowed) {
          await InAppUpdate.performImmediateUpdate();
          return;
        }
      } catch (_) {
        // Not installed from Play (e.g. a test APK): open the store page.
      }
    }
    await launchUrl(Uri.parse(storeUrl), mode: LaunchMode.externalApplication);
  }
}
