// lib/ui/dp_screen_background.dart
// The app-wide background: soft green, blue and purple light that slowly
// shifts, with a giant Dalabapay mark floating faintly on the right. Every
// page route gets it (see DPPageTransitionsBuilder), so all screens match.
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'dp_logo.dart';
import 'dp_motion.dart';
import 'dp_tokens.dart';

final bool _loop = kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST');

/// Page colour under the glows.
Color dpPageColor() => DP.isDark ? const Color(0xFF03060F) : const Color(0xFFF2F5FB);

/// Paints the page colour + [E2Backdrop] behind [child].
class DPScreenBackground extends StatelessWidget {
  final Widget child;
  const DPScreenBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: dpPageColor(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(child: E2Backdrop(light: !DP.isDark)),
          child,
        ],
      ),
    );
  }
}

/// E2 background for the dark dashboard: green, blue and purple light that
/// slowly shifts, with a giant Dalabapay mark floating faintly on the right.
class E2Backdrop extends StatefulWidget {
  /// [light] softens the glows for the light theme so text stays readable.
  const E2Backdrop({super.key, this.light = false});

  final bool light;

  @override
  State<E2Backdrop> createState() => _E2BackdropState();
}

class _E2BackdropState extends State<E2Backdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 14));

  @override
  void initState() {
    super.initState();
    if (_loop) _t.repeat();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = DPMotion.reduced(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, _) {
          final w = still ? 0.0 : math.sin(_t.value * 2 * math.pi);
          final k = widget.light ? 0.5 : 1.0;
          Widget glow(Color c, double a) => DecoratedBox(
                decoration: BoxDecoration(gradient: RadialGradient(colors: [c.withValues(alpha: a), c.withValues(alpha: 0)])),
              );
          return Stack(
            children: [
              Positioned(left: -160 + w * 30, top: -140, width: 480, height: 480, child: glow(const Color(0xFF10B981), 0.38 * k)),
              Positioned(right: -180 - w * 30, top: 220, width: 500, height: 500, child: glow(Color.lerp(const Color(0xFF2563EB), const Color(0xFF0EA5E9), (w + 1) / 2)!, 0.36 * k)),
              Positioned(left: -60, bottom: -220 + w * 20, width: 460, height: 460, child: glow(const Color(0xFF7C3AED), 0.28 * k)),
              Positioned(
                right: -110,
                top: 90 + w * 14,
                child: Transform.rotate(
                  angle: -0.14 + w * 0.06,
                  child: Opacity(opacity: widget.light ? 0.06 : 0.08, child: const DPLogoMark(size: 340)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
