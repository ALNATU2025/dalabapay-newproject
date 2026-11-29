// lib/ui/dp_pin.dart
// PIN entry pieces: gradient dots that pop in and shake on a wrong PIN,
// a round glass keypad, and the profile photo inside a spinning
// green → blue ring for the sign-in screens.
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dp_logo.dart';
import 'dp_logo_loader.dart';
import 'dp_motion.dart';
import 'dp_tokens.dart';
import 'dp_widgets.dart' show DPAvatar;

final bool _loop = kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST');

const _green = Color(0xFF10B981);
const _blue = Color(0xFF2563EB);

/// How many digits are entered. Default: round dots (PIN). [boxed]: one box
/// per digit, showing the digits when [obscure] is false (OTP codes).
class DPPinDots extends StatefulWidget {
  final int length;
  final int filled;
  final bool error;
  final bool obscure;
  final String? value;
  final bool boxed;
  const DPPinDots({
    super.key,
    required this.length,
    required this.filled,
    this.error = false,
    this.obscure = true,
    this.value,
    this.boxed = false,
  });

  @override
  State<DPPinDots> createState() => _DPPinDotsState();
}

class _DPPinDotsState extends State<DPPinDots> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void didUpdateWidget(covariant DPPinDots old) {
    super.didUpdateWidget(old);
    if (widget.error && !old.error) {
      HapticFeedback.heavyImpact();
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        final t = _shake.value;
        final dx = math.sin(t * math.pi * 6) * 10 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Semantics(
        label: '${widget.filled} of ${widget.length} digits entered',
        child: ExcludeSemantics(child: widget.boxed ? _boxes() : _dots()),
      ),
    );
  }

  Widget _dots() {
    final err = widget.error;
    return SizedBox(
      height: 40,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < widget.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TweenAnimationBuilder<double>(
                key: ValueKey('$i-${i < widget.filled}'),
                tween: Tween(begin: i < widget.filled ? 0.4 : 1, end: 1),
                duration: const Duration(milliseconds: 320),
                curve: Curves.elasticOut,
                builder: (context, s, _) {
                  final on = i < widget.filled;
                  return Transform.scale(
                    scale: s,
                    child: Container(
                      width: on ? 18 : 16,
                      height: on ? 18 : 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: on && !err ? const LinearGradient(colors: [_green, _blue]) : null,
                        color: err ? DP.red.withValues(alpha: on ? 1 : 0.12) : (on ? null : Colors.transparent),
                        border: on ? null : Border.all(color: err ? DP.red : DP.muted.withValues(alpha: 0.5), width: 2),
                        boxShadow: on && !err ? [BoxShadow(color: _green.withValues(alpha: 0.45), blurRadius: 12)] : null,
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _boxes() {
    final boxes = <Widget>[];
    for (var i = 0; i < widget.length; i++) {
      final isFilled = i < widget.filled;
      final isNext = i == widget.filled;
      if (i > 0) boxes.add(const SizedBox(width: 10));
      boxes.add(
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: DP.surface.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(DP.rMd),
              border: Border.all(
                color: widget.error ? DP.red : (isNext ? _green : DP.border),
                width: isNext || widget.error ? 1.6 : 1,
              ),
              boxShadow: isNext ? [BoxShadow(color: _green.withValues(alpha: 0.18), blurRadius: 14)] : null,
            ),
            child: isFilled
                ? (widget.obscure || widget.value == null || i >= widget.value!.length
                    ? Container(width: 10, height: 10, decoration: BoxDecoration(color: DP.ink, shape: BoxShape.circle))
                    : Text(widget.value![i], style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: DP.ink)))
                : null,
          ),
        ),
      );
    }
    return Row(children: boxes);
  }
}

/// Round glass number keys, with letters under the digits like a phone.
class DPKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  /// Bottom-left slot, e.g. the fingerprint button.
  final Widget? leftAction;
  const DPKeypad({super.key, required this.onDigit, required this.onBackspace, this.leftAction});

  static const _letters = {
    '2': 'ABC', '3': 'DEF', '4': 'GHI', '5': 'JKL', '6': 'MNO', '7': 'PQRS', '8': 'TUV', '9': 'WXYZ', '0': '+',
  };

  @override
  Widget build(BuildContext context) {
    Widget slot(Widget child) => Expanded(child: Center(child: child));
    Widget row(List<String> ds) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [for (final d in ds) slot(_Key(label: d, sub: _letters[d], onTap: () => onDigit(d)))]),
        );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row(['1', '2', '3']),
          row(['4', '5', '6']),
          row(['7', '8', '9']),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              slot(SizedBox(width: 72, height: 72, child: Center(child: leftAction ?? const SizedBox()))),
              slot(_Key(label: '0', sub: _letters['0'], onTap: () => onDigit('0'))),
              slot(_Key(
                icon: Icons.backspace_outlined,
                semantic: 'Delete',
                plain: true,
                onTap: onBackspace,
              )),
            ]),
          ),
        ],
      ),
    );
  }
}

class _Key extends StatefulWidget {
  final String? label;
  final String? sub;
  final IconData? icon;
  final String? semantic;
  final bool plain;
  final VoidCallback onTap;
  const _Key({this.label, this.sub, this.icon, this.semantic, this.plain = false, required this.onTap});

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final dark = DP.isDark;
    final glass = widget.plain
        ? Colors.transparent
        : (dark ? Colors.white.withValues(alpha: _down ? 0.16 : 0.07) : Colors.white.withValues(alpha: _down ? 0.95 : 0.62));
    return Semantics(
      button: true,
      label: widget.semantic ?? widget.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _down ? 0.9 : 1,
          duration: const Duration(milliseconds: 110),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: glass,
              border: widget.plain
                  ? null
                  : Border.all(color: _down ? _green.withValues(alpha: 0.7) : (dark ? Colors.white.withValues(alpha: 0.10) : Colors.white)),
              boxShadow: widget.plain || dark
                  ? null
                  : [BoxShadow(color: const Color(0xFF15368A).withValues(alpha: _down ? 0.14 : 0.07), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: ExcludeSemantics(
              child: widget.icon != null
                  ? Icon(widget.icon, color: DP.ink, size: 26)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(widget.label!, style: TextStyle(fontSize: 28, height: 1.05, fontWeight: FontWeight.w500, color: DP.ink)),
                        if (widget.sub != null)
                          Text(widget.sub!, style: TextStyle(fontSize: 9.5, letterSpacing: 1.6, fontWeight: FontWeight.w700, color: DP.muted)),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Profile photo in a slowly spinning green → blue ring with a soft glow.
class DPAuthAvatar extends StatefulWidget {
  final String name;
  final Uint8List? bytes;
  final double size;
  const DPAuthAvatar({super.key, required this.name, this.bytes, this.size = 96});

  @override
  State<DPAuthAvatar> createState() => _DPAuthAvatarState();
}

class _DPAuthAvatarState extends State<DPAuthAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 6));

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
    final s = widget.size;
    final still = DPMotion.reduced(context);
    return SizedBox(
      width: s + 16,
      height: s + 16,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: s + 4,
            height: s + 4,
            decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
              BoxShadow(color: _green.withValues(alpha: 0.35), blurRadius: 30, spreadRadius: 2),
              BoxShadow(color: _blue.withValues(alpha: 0.25), blurRadius: 40, offset: const Offset(10, 10)),
            ]),
          ),
          AnimatedBuilder(
            animation: _c,
            builder: (context, child) => Transform.rotate(angle: still ? 0 : _c.value * 2 * math.pi, child: child),
            child: Container(
              width: s + 12,
              height: s + 12,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(colors: [_green, _blue, Color(0xFF8B5CF6), _green]),
              ),
            ),
          ),
          Container(
            width: s + 4,
            height: s + 4,
            decoration: BoxDecoration(shape: BoxShape.circle, color: DP.isDark ? const Color(0xFF0B1020) : Colors.white),
          ),
          ClipOval(child: SizedBox(width: s, height: s, child: DPAvatar(name: widget.name, bytes: widget.bytes, size: s))),
        ],
      ),
    );
  }
}

/// Big fingerprint button that gently pulses.
class DPBiometricButton extends StatefulWidget {
  final VoidCallback onTap;
  final double size;
  const DPBiometricButton({super.key, required this.onTap, this.size = 56});

  @override
  State<DPBiometricButton> createState() => _DPBiometricButtonState();
}

class _DPBiometricButtonState extends State<DPBiometricButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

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
    final s = widget.size;
    return Semantics(
      button: true,
      label: 'Use fingerprint or face',
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = DPMotion.reduced(context) ? 0.0 : _c.value;
            return SizedBox(
              width: s + 16,
              height: s + 16,
              child: Stack(alignment: Alignment.center, children: [
                Opacity(
                  opacity: (1 - t) * 0.5,
                  child: Container(
                    width: s + 16 * t,
                    height: s + 16 * t,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _green, width: 2)),
                  ),
                ),
                Container(
                  width: s,
                  height: s,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_green, _blue]),
                    boxShadow: [BoxShadow(color: _green.withValues(alpha: 0.4), blurRadius: 18, offset: const Offset(0, 6))],
                  ),
                  child: Icon(Icons.fingerprint_rounded, color: Colors.white, size: s * 0.6),
                ),
              ]),
            );
          },
        ),
      ),
    );
  }
}

/// Layout shared by the unlock screens: logo, photo in its ring, greeting,
/// PIN dots, keypad and links — over the app background.
class DPPinLayout extends StatelessWidget {
  final String name;
  final Uint8List? photo;
  final String greeting;
  final String title;
  final String subtitle;
  final String? notice;
  final int filled;
  final String error;
  final bool checking;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;
  final List<Widget> footer;

  const DPPinLayout({
    super.key,
    required this.name,
    this.photo,
    this.greeting = 'Welcome back,',
    required this.title,
    required this.subtitle,
    this.notice,
    required this.filled,
    required this.error,
    required this.checking,
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
    this.footer = const [],
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight - 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(children: [
                  const DPWordmark(height: 26),
                  if (notice != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _blue.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(notice!, style: TextStyle(color: DP.isDark ? const Color(0xFF93C5FD) : _blue, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                  ],
                  const SizedBox(height: 18),
                  DPAppear(scaleFrom: 0.8, child: DPAuthAvatar(name: name, bytes: photo, size: 88)),
                  const SizedBox(height: 12),
                  DPAppear(
                    delay: const Duration(milliseconds: 100),
                    child: Column(children: [
                      Text(greeting, style: DP.body.copyWith(color: DP.muted)),
                      Text(title, textAlign: TextAlign.center, style: DP.title.copyWith(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                      const SizedBox(height: 4),
                      Text(subtitle, textAlign: TextAlign.center, style: DP.caption.copyWith(color: DP.muted)),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  DPPinDots(length: 6, filled: filled, error: error.isNotEmpty),
                  SizedBox(
                    height: 34,
                    child: Center(
                      child: checking
                          ? const DPLogoLoader(size: 28, ring: false)
                          : (error.isNotEmpty
                              ? Text(error, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(color: DP.red, fontSize: 13, fontWeight: FontWeight.w600))
                              : null),
                    ),
                  ),
                ]),
                Column(children: [
                  DPKeypad(
                    onDigit: onDigit,
                    onBackspace: onBackspace,
                    leftAction: onBiometric == null ? null : DPBiometricButton(onTap: onBiometric!, size: 52),
                  ),
                  const SizedBox(height: 8),
                  ...footer,
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
