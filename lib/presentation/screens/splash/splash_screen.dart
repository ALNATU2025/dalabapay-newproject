// lib/presentation/screens/splash/splash_screen.dart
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

class _SplashScreenState extends State<SplashScreen> {
  /// 1.5 s at least (longer if the session check takes longer). A test build can hold it longer to inspect it:
  /// `flutter build apk --dart-define=SPLASH_SECONDS=10`.
  static const _testSeconds = int.fromEnvironment('SPLASH_SECONDS');
  static const _splashDuration =
      _testSeconds > 0 ? Duration(seconds: _testSeconds) : Duration(milliseconds: 1500);

  @override
  void initState() {
    super.initState();
    _checkRouteAfterSplash();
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
        body: Center(child: DPLogoMark(size: 56)),
      );
    }
    // App: the logo with a ring spinning around it, on the brand colour
    // (the same colour as the phone's own start-up screen).
    return Scaffold(
      backgroundColor: splashColor,
      body: SizedBox.expand(
        child: Center(
          child: SizedBox(
            key: const ValueKey('splash-spinner'),
            width: 132,
            height: 132,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const SizedBox.expand(
                  child: CircularProgressIndicator(
                    strokeWidth: 4,
                    strokeCap: StrokeCap.round,
                    color: Color(0xFF10B981),
                    backgroundColor: Color(0x26FFFFFF),
                  ),
                ),
                Container(
                  width: 96,
                  height: 96,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
                  child: const DPLogoMark(size: 64),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Splash background — also in android/app/src/main/res (splash colour).
const splashColor = Color(0xFF0E2766);
