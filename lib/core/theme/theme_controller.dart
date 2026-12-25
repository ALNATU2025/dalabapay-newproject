// lib/core/theme/theme_controller.dart
// Light / Dark / System theme switch. The person's choice is saved on the
// device (app and web) and restored when the app opens again.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../ui/dp_tokens.dart';

class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController._() : super(ThemeMode.light);

  static final ThemeController instance = ThemeController._();

  /// Whether the app is showing dark colours right now.
  bool get isDark => DP.isDark;

  /// True once the person picked a theme in Settings; an account default
  /// (dark for Sierra Leone) never overrides their choice.
  bool userChose = false;

  static const _storage = FlutterSecureStorage();
  static const _key = 'theme_mode';

  void setMode(ThemeMode mode) {
    userChose = true;
    value = mode;
    apply();
    _storage.write(key: _key, value: mode.name).catchError((_) {});
  }

  /// Brings back the theme the person picked last time (before the first
  /// frame, so the app doesn't flash light first).
  Future<void> restore() async {
    try {
      final saved = await _storage.read(key: _key).timeout(const Duration(seconds: 2));
      final mode = ThemeMode.values.where((m) => m.name == saved).firstOrNull;
      if (mode == null) return;
      userChose = true;
      value = mode;
    } catch (_) {
      // Storage unavailable: keep the default.
    }
  }

  /// The account's default look, unless the person chose one themselves.
  void accountDefault({required bool dark}) {
    if (userChose) return;
    final mode = dark ? ThemeMode.dark : ThemeMode.light;
    if (value == mode) return;
    value = mode;
    apply();
  }

  /// Works out light/dark from the mode (and the phone's setting for
  /// "System"), updates the colour tokens and the status bar, then tells
  /// listeners to rebuild.
  void apply() {
    final platformDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    final dark = switch (value) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => platformDark,
    };
    final changed = DP.isDark != dark;
    DP.isDark = dark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: DP.surface,
        systemNavigationBarIconBrightness:
            dark ? Brightness.light : Brightness.dark,
      ),
    );
    if (changed) notifyListeners();
  }

  static String label(ThemeMode m) => switch (m) {
        ThemeMode.light => 'Normal',
        ThemeMode.dark => 'Dark',
        ThemeMode.system => 'System',
      };
}

/// Rebuilds every widget below it when the theme changes, including
/// `const` widgets that Flutter would otherwise skip, so all colours switch
/// at once without losing the current screen.
class ThemeRefresher extends StatefulWidget {
  final Widget child;
  const ThemeRefresher({super.key, required this.child});

  @override
  State<ThemeRefresher> createState() => _ThemeRefresherState();
}

class _ThemeRefresherState extends State<ThemeRefresher>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ThemeController.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    ThemeController.instance.removeListener(_refresh);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (ThemeController.instance.value == ThemeMode.system) {
      ThemeController.instance.apply();
    }
  }

  void _refresh() {
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    if (!mounted) return;
    (context as Element).visitChildren(mark);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
