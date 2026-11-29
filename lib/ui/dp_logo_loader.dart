// lib/ui/dp_logo_loader.dart
// The app's loading indicator: the Dalabapay mark with its three chevrons
// lighting up one after another, flowing downward, inside a spinning
// green → blue ring.
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'dp_motion.dart';

final bool _loop = kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST');

class DPLogoLoader extends StatefulWidget {
  /// Overall size (ring included).
  final double size;

  /// Spinning ring around the mark. Defaults to on for sizes of 32 and up.
  final bool? ring;

  /// White disc behind the mark, for use on coloured buttons.
  final bool disc;

  final String semanticLabel;

  const DPLogoLoader({super.key, this.size = 56, this.ring, this.disc = false, this.semanticLabel = 'Loading'});

  @override
  State<DPLogoLoader> createState() => _DPLogoLoaderState();
}

class _DPLogoLoaderState extends State<DPLogoLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  static const _layers = [
    'assets/images/logo_mark_top.png',
    'assets/images/logo_mark_mid.png',
    'assets/images/logo_mark_bot.png',
  ];

  @override
  void initState() {
    super.initState();
    if (_loop) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // 0 → 1 → 0 bump over the first 45% of the cycle, flat after.
  static double _bump(double t) {
    if (t < 0 || t > 0.45) return 0;
    return math.sin(t / 0.45 * math.pi);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      var s = widget.size;
      if (box.hasBoundedWidth) s = math.min(s, box.maxWidth);
      if (box.hasBoundedHeight) s = math.min(s, box.maxHeight);
      return _build(context, s);
    });
  }

  Widget _build(BuildContext context, double s) {
    final ring = widget.ring ?? s >= 32;
    final still = DPMotion.reduced(context) || !_loop;
    final markH = s * (ring ? 0.56 : (widget.disc ? 0.66 : 0.9));
    final markW = markH * 404 / 512;

    return Semantics(
      label: widget.semanticLabel,
      liveRegion: true,
      child: SizedBox(
        width: s,
        height: s,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final v = still ? 0.2 : _c.value;
            return Stack(
              alignment: Alignment.center,
              children: [
                if (widget.disc)
                  Container(
                    width: s,
                    height: s,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  ),
                if (ring)
                  Transform.rotate(
                    angle: v * 2 * math.pi,
                    child: CustomPaint(size: Size.square(s), painter: _RingPainter(stroke: math.max(2.0, s * 0.055))),
                  ),
                SizedBox(
                  width: markW,
                  height: markH,
                  child: Stack(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Builder(builder: (_) {
                          final b = still ? 1.0 : _bump((v - i * 0.16) % 1.0);
                          return Transform.translate(
                            offset: Offset(0, markH * 0.07 * b),
                            child: Opacity(
                              opacity: still ? 1 : 0.35 + 0.65 * b,
                              child: Image.asset(
                                _layers[i],
                                width: markW,
                                height: markH,
                                fit: BoxFit.contain,
                                gaplessPlayback: true,
                                errorBuilder: (_, __, ___) => const SizedBox(),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double stroke;
  _RingPainter({required this.stroke});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2 + 1);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [Color(0x0010B981), Color(0xFF10B981), Color(0xFF2563EB)],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawArc(r, 0.15, 2 * math.pi * 0.8, false, paint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.stroke != stroke;
}
