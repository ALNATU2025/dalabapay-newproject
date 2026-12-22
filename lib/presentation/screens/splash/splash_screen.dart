// lib/presentation/screens/splash/splash_screen.dart
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../ui/ui.dart';
import '../auth/login_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../../../core/quick_login.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late Animation<double> _fade;
  late Animation<double> _scale;

  static const _splashDuration = Duration(milliseconds: 2600);

  @override
  void initState() {
    super.initState();
    _mainController = AnimationController(
      vsync: this,
      duration: _splashDuration,
    );
    _fade = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
    );
    _scale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
      ),
    );
    _mainController.forward();

    _checkRouteAfterSplash();
  }

  @override
  void dispose() {
    _mainController.dispose();
    super.dispose();
  }

  /// Saved login → unlock with PIN; first launch → onboarding; else login.
  Future<void> _checkRouteAfterSplash() async {
    api.warmUp();
    final results = await Future.wait([
      Session.instance.restore(),
      api.readFlag('onboarded'),
      // No splash screen on the website: go straight on.
      if (!kIsWeb) Future.delayed(_splashDuration),
    ]);
    if (!mounted) return;
    final loggedIn = results[0] == true;
    final onboarded = results[1] == true;
    // Session expired but this phone can sign back in with the PIN.
    if (!loggedIn && await QuickLogin.available) {
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/quick-login');
      return;
    }
    if (!mounted) return;
    if (loggedIn) {
      Navigator.pushReplacementNamed(
        context,
        Session.instance.user!.pinSet ? '/pin-login' : '/pin-setup',
      );
      return;
    }
    // Website: the front page (log in / sign up / get the app).
    if (kIsWeb) {
      Navigator.pushReplacementNamed(context, '/landing');
      return;
    }
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) =>
            onboarded ? const LoginScreen() : const DPScreenBackground(child: OnboardingScreen()),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Website: no splash screen, just the logo loader while the saved
    // session is checked (usually a blink).
    if (kIsWeb) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: DPLogoLoader(size: 56)),
      );
    }
    // App: a short brand intro on a deep aurora. The three chevrons drop
    // in one by one, the name types itself in, then the mark keeps flowing
    // (it is the loader) while the session is checked.
    return _FullDisplay(child: _intro(context));
  }

  Widget _intro(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF03060F),
      body: Stack(
        children: [
          const Positioned.fill(child: E2Backdrop()),
          LayoutBuilder(
            builder: (context, c) {
              final unit = math.min(c.maxWidth, c.maxHeight * 0.6);
              final logo = (unit * 0.30).clamp(72.0, 150.0);
              final title = (unit * 0.115).clamp(30.0, 54.0);
              return AnimatedBuilder(
                animation: _mainController,
                builder: (context, _) {
                  final t = _mainController.value;
                  return SafeArea(
                    child: Column(
                      children: [
                        const Spacer(flex: 5),
                        FadeTransition(
                          opacity: _fade,
                          child: ScaleTransition(scale: _scale, child: _mark(t, logo)),
                        ),
                        SizedBox(height: logo * 0.22),
                        _name(t, title),
                        const SizedBox(height: 10),
                        Opacity(
                          opacity: _iv(t, 0.62, 0.82),
                          child: Transform.translate(
                            offset: Offset(0, 10 * (1 - _iv(t, 0.62, 0.82))),
                            child: Text(
                              'Smart Life  ·  Fast Pay',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 15, letterSpacing: 2, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ),
                        const Spacer(flex: 6),
                        Opacity(
                          opacity: _iv(t, 0.5, 0.75),
                          child: Column(children: [
                            Container(
                              width: 140,
                              height: 4,
                              alignment: Alignment.centerLeft,
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(2)),
                              child: FractionallySizedBox(
                                widthFactor: Curves.easeInOut.transform(t),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(2),
                                    gradient: const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF38BDF8)]),
                                    boxShadow: [BoxShadow(color: const Color(0xFF10B981).withValues(alpha: 0.6), blurRadius: 8)],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.verified_user_rounded, size: 14, color: Colors.white.withValues(alpha: 0.55)),
                              const SizedBox(width: 6),
                              Text('Secure payments  ·  Nigeria & Sierra Leone',
                                  style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 12)),
                            ]),
                          ]),
                        ),
                        const SizedBox(height: 22),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  /// 0 → 1 between [a] and [b] of the intro.
  static double _iv(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  static const _layers = [
    'assets/images/logo_mark_top.png',
    'assets/images/logo_mark_mid.png',
    'assets/images/logo_mark_bot.png',
  ];

  Widget _mark(double t, double logo) {
    final size = logo / 0.9; // DPLogoLoader(ring: false) draws the mark at 90%
    final markH = logo;
    final markW = markH * 404 / 512;
    // Two rings ripple out once the mark has landed.
    Widget ring(double start) {
      final r = _iv(t, start, start + 0.4);
      return Opacity(
        opacity: (1 - r) * (r > 0 ? 0.6 : 0),
        child: Container(
          width: size * (0.9 + r * 0.9),
          height: size * (0.9 + r * 0.9),
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFF34D399), width: 2)),
        ),
      );
    }

    final landed = t > 0.56;
    return SizedBox(
      width: size * 1.9,
      height: size * 1.9,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
              BoxShadow(color: const Color(0xFF10B981).withValues(alpha: 0.35 * _iv(t, 0.2, 0.6)), blurRadius: logo, spreadRadius: logo * 0.1),
            ]),
          ),
          ring(0.45),
          ring(0.6),
          if (landed)
            DPLogoLoader(size: size, ring: false, semanticLabel: 'Dalabapay is loading')
          else
            SizedBox(
              width: markW,
              height: markH,
              child: Stack(children: [
                for (var i = 0; i < 3; i++)
                  Builder(builder: (_) {
                    final e = _iv(t, 0.06 + i * 0.1, 0.36 + i * 0.1);
                    final y = Curves.elasticOut.transform(e);
                    return Opacity(
                      opacity: e.clamp(0.0, 1.0) > 0 ? math.min(1, e * 3) : 0,
                      child: Transform.translate(
                        offset: Offset(0, -markH * 0.6 * (1 - y)),
                        child: Image.asset(_layers[i], width: markW, height: markH, fit: BoxFit.contain, gaplessPlayback: true,
                            errorBuilder: (_, __, ___) => const SizedBox()),
                      ),
                    );
                  }),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _name(double t, double size) {
    const word = 'Dalabapay';
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Semantics(
        label: 'Dalabapay',
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < word.length; i++)
                Builder(builder: (_) {
                  final e = _iv(t, 0.34 + i * 0.03, 0.54 + i * 0.03);
                  final pay = i >= 6;
                  final color = pay ? Color.lerp(const Color(0xFF34D399), const Color(0xFF38BDF8), (i - 6) / 2)! : Colors.white;
                  return Opacity(
                    opacity: e,
                    child: Transform.translate(
                      offset: Offset(0, 18 * (1 - Curves.easeOutBack.transform(e))),
                      child: Text(word[i], style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w800, letterSpacing: -0.5, height: 1.1)),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}


/// Some phones (seen on a Samsung Galaxy A55, One UI 8.5 / Android 16) tell
/// the app a narrower screen for the first seconds after launch, which is
/// exactly when the splash shows: it was drawn on the left ~70% with black
/// beside it. When the reported width is clearly narrower than the phone's
/// real display, lay the splash out at the display's width instead.
class _FullDisplay extends StatelessWidget {
  final Widget child;
  const _FullDisplay({required this.child});

  /// The display's width in logical pixels for the current orientation, or
  /// null when it can't be read.
  static double? displayWidth(BuildContext context) {
    final view = View.maybeOf(context);
    if (view == null) return null;
    try {
      final d = view.display;
      if (d.devicePixelRatio <= 0) return null;
      final s = d.size / d.devicePixelRatio;
      final portrait = MediaQuery.sizeOf(context).height >= MediaQuery.sizeOf(context).width;
      return portrait ? math.min(s.width, s.height) : math.max(s.width, s.height);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final real = displayWidth(context);
    // Only a phone-sized screen reported more than 8% too narrow.
    if (real == null || real > 700 || real <= mq.size.width * 1.08) return child;
    return OverflowBox(
      alignment: Alignment.topLeft,
      minWidth: real,
      maxWidth: real,
      child: MediaQuery(
        data: mq.copyWith(size: Size(real, mq.size.height)),
        child: SizedBox(width: real, child: child),
      ),
    );
  }
}
