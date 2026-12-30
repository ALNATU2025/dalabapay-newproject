// lib/ui/dp_logo_loader.dart
// The app's loading indicator: the Dalabapay mark in the middle with a
// green ring spinning around it (just the ring when it is tiny).
// ring: false gives the logo alone with its chevrons lighting up (splash).
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'dp_logo.dart';
import 'dp_motion.dart';

final bool _loop = kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST');

class DPLogoLoader extends StatefulWidget {
  /// Overall size (ring included).
  final double size;

  /// false: the logo alone, chevrons lighting up, no ring (the splash).
  final bool? ring;

  /// White disc behind the mark, for use on coloured buttons.
  final bool disc;

  final String semanticLabel;

  const DPLogoLoader({super.key, this.size = 56, this.ring, this.disc = false, this.semanticLabel = 'Loading'});

  @override
  State<DPLogoLoader> createState() => _DPLogoLoaderState();
}

class _DPLogoLoaderState extends State<DPLogoLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _chevrons ? 1500 : 900),
  );

  /// ring: false → the logo alone, its three chevrons lighting up one after
  /// another (the splash and small inline spots). Otherwise the logo with a
  /// green ring spinning around it.
  bool get _chevrons => widget.ring == false;

  static const _layers = [
    'assets/images/logo_mark_top.png',
    'assets/images/logo_mark_mid.png',
    'assets/images/logo_mark_bot.png',
  ];

  // 0 → 1 → 0 bump over the first 45% of the cycle, flat after.
  static double _bump(double t) {
    if (t < 0 || t > 0.45) return 0;
    return math.sin(t / 0.45 * math.pi);
  }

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

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      var s = widget.size;
      if (box.hasBoundedWidth) s = math.min(s, box.maxWidth);
      if (box.hasBoundedHeight) s = math.min(s, box.maxHeight);
      return _build(context, s);
    });
  }

  Widget _chevronMark(BuildContext context, double s) {
    final still = DPMotion.reduced(context) || !_loop;
    final markH = s * (widget.disc ? 0.66 : 0.9);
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
            return Stack(alignment: Alignment.center, children: [
              if (widget.disc)
                Container(width: s, height: s, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
              SizedBox(
                width: markW,
                height: markH,
                child: Stack(children: [
                  for (var i = 0; i < 3; i++)
                    Builder(builder: (_) {
                      final b = still ? 1.0 : _bump((v - i * 0.16) % 1.0);
                      return Transform.translate(
                        offset: Offset(0, markH * 0.07 * b),
                        child: Opacity(
                          opacity: still ? 1 : 0.35 + 0.65 * b,
                          child: Image.asset(_layers[i], width: markW, height: markH, fit: BoxFit.contain, gaplessPlayback: true, errorBuilder: (_, __, ___) => const SizedBox()),
                        ),
                      );
                    }),
                ]),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _build(BuildContext context, double s) {
    if (_chevrons) return _chevronMark(context, s);
    final ring = s >= 32;
    final still = DPMotion.reduced(context) || !_loop;
    final markH = s * 0.5;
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
            final stroke = math.max(2.0, s * 0.06);
            return Stack(
              alignment: Alignment.center,
              children: [
                if (widget.disc)
                  Container(
                    width: s,
                    height: s,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  ),
                // Faint full track, then the green arc spinning around it.
                CustomPaint(size: Size.square(s), painter: _RingPainter(stroke: stroke, track: true)),
                Transform.rotate(
                  angle: v * 2 * math.pi,
                  child: CustomPaint(size: Size.square(s), painter: _RingPainter(stroke: stroke)),
                ),
                // The logo sits still in the middle (left out when tiny, e.g. in a button).
                if (ring)
                  Image.asset(
                    DPAssets.mark,
                    width: markW,
                    height: markH,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => const SizedBox(),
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
  final bool track;
  _RingPainter({required this.stroke, this.track = false});

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(stroke / 2 + 1);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track ? const Color(0x2610B981) : const Color(0xFF10B981);
    if (track) {
      canvas.drawArc(r, 0, 2 * math.pi, false, paint);
    } else {
      canvas.drawArc(r, -math.pi / 2, 2 * math.pi * 0.28, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.stroke != stroke || old.track != track;
}
