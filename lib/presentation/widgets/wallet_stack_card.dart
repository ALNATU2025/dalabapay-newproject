// lib/presentation/widgets/wallet_stack_card.dart
// The new wallet card (design "E1 + E2"): a compact card whose blue-green
// gradient slowly flows, with a glowing edge that shifts green ↔ blue, a light
// sweep and the Dalabapay mark floating faintly in the corner. The green
// Earnings card peeks out behind it, and the main actions hang off its
// bottom edge as outlined pills. History sits next to the label.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ui/ui.dart';
import 'photo_banner.dart' show kLoopAnimations;

class WalletPill {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const WalletPill(this.label, this.color, this.onTap);
}

class WalletStackCard extends StatefulWidget {
  final double balance;
  final double earnings;
  final bool visible;
  final VoidCallback onToggleVisible;
  final VoidCallback onEarnings;
  final VoidCallback onHistory;
  final List<WalletPill> pills;

  /// E2: a dark card with a neon edge and a scanning light; Earnings shows
  /// inside the card instead of on a card behind it.
  final bool neon;

  const WalletStackCard({
    super.key,
    this.neon = false,
    required this.balance,
    required this.earnings,
    required this.visible,
    required this.onToggleVisible,
    required this.onEarnings,
    required this.onHistory,
    required this.pills,
  });

  @override
  State<WalletStackCard> createState() => _WalletStackCardState();
}

class _WalletStackCardState extends State<WalletStackCard> with SingleTickerProviderStateMixin {
  // One slow clock drives every effect (12 s loop).
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 12));

  static const _flow = [Color(0xFF15368A), Color(0xFF1D4ED8), Color(0xFF0E7490), Color(0xFF0F766E), Color(0xFF079A68)];
  static const _mint = Color(0xFF6EE7B7);
  static const _green = Color(0xFF10B981);
  static const _blue = Color(0xFF3B82F6);

  static const TextStyle _amount = TextStyle(
    color: Colors.white,
    fontSize: 30,
    height: 1.1,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  @override
  void initState() {
    super.initState();
    if (kLoopAnimations) _t.repeat();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = DPMotion.reduced(context);
    return AnimatedBuilder(
      animation: _t,
      builder: (context, _) {
        final v = still ? 0.0 : _t.value;
        final wave = math.sin(v * 2 * math.pi); // -1 … 1
        return Padding(
          padding: EdgeInsets.zero,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // The Earnings cards behind (they float a little).
              if (!widget.neon) Positioned(
                left: 28,
                right: 28,
                top: 0 + wave * 2,
                height: 110,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(colors: [const Color(0xFF047857).withValues(alpha: 0.5), _green.withValues(alpha: 0.5)]),
                  ),
                ),
              ),
              if (!widget.neon) Positioned(
                left: 13,
                right: 13,
                top: 9 - wave * 2,
                height: 120,
                child: _earningsTab(),
              ),
              // The wallet card.
              Padding(
                padding: EdgeInsets.only(top: widget.neon ? 0 : 30, bottom: 22),
                child: _card(v, wave),
              ),
              // Actions hanging off the bottom edge.
              Positioned(
                left: 14,
                right: 14,
                bottom: 0,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        for (var i = 0; i < widget.pills.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          _pill(widget.pills[i]),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _earningsTab() {
    return Semantics(
      button: true,
      label: 'Earnings ${DP.naira(widget.earnings)}',
      child: GestureDetector(
        onTap: widget.onEarnings,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 7, 14, 0),
          alignment: Alignment.topRight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xFF0F766E), Color(0xFF14B8A6)]),
          ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_awesome_rounded, size: 12, color: Colors.white),
                const SizedBox(width: 5),
                Text(
                  'EARNINGS ${widget.visible ? DP.naira(widget.earnings) : '• • • •'}',
                  style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.3),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, size: 16, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(double v, double wave) {
    // Flowing gradient: the colour band slides across and back.
    final shift = wave * 0.9;
    final edge = Color.lerp(_green, _blue, (wave + 1) / 2)!;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(color: edge.withValues(alpha: 0.75), blurRadius: 0, spreadRadius: 1),
          BoxShadow(color: edge.withValues(alpha: 0.32), blurRadius: 30, offset: const Offset(0, 14)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          decoration: BoxDecoration(
            // Dark mode: the dark neon card. Light mode: the same card on a
            // flowing green ↔ blue gradient.
            gradient: widget.neon && DP.isDark
                ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF141826), Color(0xFF0B1020)])
                : LinearGradient(
                    begin: Alignment(-1.4 + shift, -1),
                    end: Alignment(1.4 + shift, 1),
                    colors: _flow,
                  ),
          ),
          child: Stack(
            children: [
              // E2: a soft light scanning down the card.
              if (widget.neon)
                Positioned(
                  left: 0,
                  right: 0,
                  top: -30 + ((v * 3) % 1) * 200,
                  height: 30,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [_mint.withValues(alpha: 0), _mint.withValues(alpha: 0.09), _mint.withValues(alpha: 0)],
                        ),
                      ),
                    ),
                  ),
                ),
              // Faint logo mark, floating.
              Positioned(
                right: -22,
                top: -12 + wave * 5,
                child: Transform.rotate(
                  angle: -0.12 + wave * 0.04,
                  child: const Opacity(opacity: 0.10, child: DPLogoMark(size: 130)),
                ),
              ),
              // Light sweep (crosses in the first ~40% of each loop).
              Positioned.fill(
                child: IgnorePointer(
                  child: Align(
                    alignment: Alignment(-2.2 + (v.clamp(0.0, 0.4) / 0.4) * 4.4, 0),
                    child: Transform.rotate(
                      angle: 0.35,
                      child: Container(
                        width: 90,
                        height: 260,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: 0.20),
                            Colors.white.withValues(alpha: 0),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Wallet Balance', style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 14.5, fontWeight: FontWeight.w500)),
                        const SizedBox(width: 6),
                        Semantics(
                          button: true,
                          label: 'Transaction history',
                          child: InkResponse(
                            radius: 20,
                            onTap: widget.onHistory,
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.history_rounded, size: 20, color: _mint),
                            ),
                          ),
                        ),
                        const Spacer(),
                        Image.asset('assets/images/dalabapay_logo_white.png', height: 15, errorBuilder: (_, __, ___) => const SizedBox()),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 38,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              child: Align(
                                key: ValueKey(widget.visible),
                                alignment: Alignment.centerLeft,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: widget.visible
                                      ? Semantics(
                                          label: 'Balance ${DP.naira(widget.balance)}',
                                          child: ExcludeSemantics(
                                            child: DPCountUp(value: widget.balance, format: (x) => DP.naira(x), style: _amount),
                                          ),
                                        )
                                      : Semantics(
                                          label: 'Balance hidden',
                                          child: ExcludeSemantics(child: Text('${DP.currencySymbol} • • • • • •', style: _amount)),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Semantics(
                          button: true,
                          label: widget.visible ? 'Hide balance' : 'Show balance',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              HapticFeedback.lightImpact();
                              widget.onToggleVisible();
                            },
                            child: Container(
                              width: 54,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                              ),
                              child: Icon(widget.visible ? DPIcons.eyeOff : DPIcons.eye, color: Colors.white, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (widget.neon) ...[
                      const SizedBox(height: 6),
                      Semantics(
                        button: true,
                        label: 'Earnings ${DP.naira(widget.earnings)}',
                        child: GestureDetector(
                          onTap: widget.onEarnings,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
                            decoration: BoxDecoration(
                              color: DP.isDark ? _green.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: ExcludeSemantics(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Earnings ${widget.visible ? DP.naira(widget.earnings) : '• • • •'}',
                                    style: TextStyle(color: DP.isDark ? _mint : Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                                  ),
                                  Icon(Icons.chevron_right_rounded, size: 16, color: DP.isDark ? _mint : Colors.white),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(WalletPill p) {
    final dark = Color.lerp(p.color, Colors.black, 0.25)!;
    // Dark pills only on the dark card; light mode keeps white pills.
    final neon = widget.neon && DP.isDark;
    return Material(
      color: neon ? Color.lerp(const Color(0xFF060A16), p.color, 0.08) : DP.surface,
      shape: StadiumBorder(side: BorderSide(color: p.color, width: 1.5)),
      elevation: 0,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: p.onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: neon ? const [] : [BoxShadow(color: p.color.withValues(alpha: 0.15), blurRadius: 16, offset: const Offset(0, 8))],
          ),
          child: Text(p.label, style: TextStyle(color: neon || DP.isDark ? Color.lerp(p.color, Colors.white, 0.35) : dark, fontSize: 14, fontWeight: FontWeight.w700)),
        ),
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
    if (kLoopAnimations) _t.repeat();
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
