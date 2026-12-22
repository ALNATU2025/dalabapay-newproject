// lib/core/app_lock.dart
// Phone app only: when Dalabapay has been in the background for 2 minutes
// or more, it asks for the PIN (or fingerprint / face) again before showing
// the wallet. Someone who picks up an unlocked phone can't open the app and
// see balances or send money.
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../ui/dp_responsive.dart';
import 'api/session.dart';

class AppLockGuard extends StatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;

  /// Routes where the person isn't signed in yet, or is already unlocking.
  final Set<String?> openRoutes;
  final Duration after;

  const AppLockGuard({
    super.key,
    required this.child,
    required this.navigatorKey,
    required this.openRoutes,
    this.after = const Duration(minutes: 2),
  });

  @override
  State<AppLockGuard> createState() => _AppLockGuardState();
}

class _AppLockGuardState extends State<AppLockGuard> with WidgetsBindingObserver {
  DateTime? _leftAt;
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    if (!kIsWeb) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _leftAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;
      if (left != null && shouldLock(left, DateTime.now())) _lock();
    }
  }

  /// True when the app was away long enough and someone is signed in on a
  /// wallet screen with a PIN set.
  @visibleForTesting
  bool shouldLock(DateTime left, DateTime now) {
    if (_showing || now.difference(left) < widget.after) return false;
    final s = Session.instance;
    if (!s.loggedIn || !(s.user?.pinSet ?? false)) return false;
    final route = DPRouteWatcher.instance.current.value;
    return route != '/pin-lock' && !widget.openRoutes.contains(route);
  }

  Future<void> _lock() async {
    final nav = widget.navigatorKey.currentState;
    if (nav == null) return;
    _showing = true;
    try {
      await nav.pushNamed('/pin-lock');
    } finally {
      _showing = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
