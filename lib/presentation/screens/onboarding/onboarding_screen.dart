// lib/presentation/screens/onboarding/onboarding_screen.dart
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/api/api.dart';
import '../../../ui/ui.dart';
import '../auth/login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();

  // Slide images live in assets/images/ (listed in pubspec.yaml).
  // Slide 1 follows the design. Slides 2 and 3 keep the design's layout but
  // describe features the app really has (the design's POS and Mastercard
  // slides advertise services with no backend yet).
  final List<OnboardingData> _onboardingData = [
    OnboardingData(
      image: 'assets/images/onboarding_1.jpg',
      icon: DPIcons.wallet,
      eyebrow: 'Wallet & bills',
      title: 'Manage Your\nWallet & Pay Bills',
      description:
          'Top up your wallet, pay bills, buy airtime, data and more — all in one place.',
    ),
    OnboardingData(
      image: 'assets/images/onboarding_2.jpg',
      icon: DPIcons.bolt,
      eyebrow: 'Instant · 24/7',
      title: 'Instant Payments,\n24/7',
      description:
          'No queue, no stress. Airtime, data, TV and electricity delivered in seconds — any time of day.',
    ),
    OnboardingData(
      image: 'assets/images/onboarding_3.jpg',
      icon: DPIcons.sparkle,
      eyebrow: 'Earn rewards',
      title: 'Earn As\nYou Pay',
      description:
          'Get commission on eligible payments and rewards when friends join with your code.',
    ),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final d in _onboardingData) {
      precacheImage(AssetImage(d.image), context, onError: (e, _) {
        debugPrint('Could not precache ${d.image}: $e');
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finishOnboarding() {
    api.setFlag('onboarded');
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, __, ___) => const LoginScreen(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  void _goToNextPage() {
    if (_selectedIndex < _onboardingData.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _onboardingData.length;
    final isLast = _selectedIndex == n - 1;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 14, 4),
              child: Row(children: [
                const DPWordmark(height: 26),
                const Spacer(),
                AnimatedOpacity(
                  opacity: isLast ? 0 : 1,
                  duration: DPMotion.fast,
                  child: TextButton(
                    onPressed: isLast ? null : _finishOnboarding,
                    style: TextButton.styleFrom(
                      backgroundColor: DP.surface.withValues(alpha: 0.6),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: Text('Skip', style: TextStyle(color: DP.ink, fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: n,
                onPageChanged: (index) => setState(() => _selectedIndex = index),
                itemBuilder: (context, index) => AnimatedBuilder(
                  animation: _pageController,
                  builder: (context, _) {
                    final page = _pageController.hasClients && _pageController.position.haveDimensions
                        ? (_pageController.page ?? _selectedIndex.toDouble())
                        : _selectedIndex.toDouble();
                    return OnboardingContent(data: _onboardingData[index], delta: index - page);
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 20, 18),
              child: Row(
                children: [
                  for (var i = 0; i < n; i++)
                    AnimatedDot(isActive: i == _selectedIndex),
                  const Spacer(),
                  _NextButton(progress: (_selectedIndex + 1) / n, last: isLast, onTap: _goToNextPage),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Onboarding Data Model
class OnboardingData {
  final String image;
  final IconData icon;
  final String eyebrow;
  final String title;
  final String description;

  OnboardingData({
    required this.image,
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.description,
  });
}

const _green = Color(0xFF10B981);
const _blue = Color(0xFF2563EB);

/// One slide: a rounded photo card with parallax and a glass tag, then the
/// title (last line in the brand gradient) and the description.
class OnboardingContent extends StatelessWidget {
  final OnboardingData data;

  /// How far this page is from the centre (-1 … 1), for the parallax.
  final double delta;

  const OnboardingContent({super.key, required this.data, this.delta = 0});

  @override
  Widget build(BuildContext context) {
    final d = delta.clamp(-1.0, 1.0);
    final fade = (1 - d.abs() * 1.4).clamp(0.0, 1.0);
    final lines = data.title.split('\n');
    final head = lines.length > 1 ? lines.sublist(0, lines.length - 1).join('\n') : '';
    final accent = lines.last;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Expanded(
            child: Transform.scale(
              scale: 1 - d.abs() * 0.08,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(34),
                  boxShadow: [
                    BoxShadow(color: _blue.withValues(alpha: 0.18), blurRadius: 30, offset: const Offset(0, 16)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(34),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Transform.translate(
                        offset: Offset(d * 80, 0),
                        child: Transform.scale(
                          scale: 1.18,
                          child: Image.asset(
                            data.image,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: DP.mint,
                              child: Icon(data.icon, size: 64, color: DP.green),
                            ),
                          ),
                        ),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0.55, 1],
                            colors: [Color(0x00000000), Color(0xAA061238)],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        bottom: 16,
                        child: Transform.translate(
                          offset: Offset(d * -40, 0),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(8, 7, 14, 7),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: [_green, _blue]),
                                ),
                                child: Icon(data.icon, size: 16, color: Colors.white),
                              ),
                              const SizedBox(width: 8),
                              Text(data.eyebrow, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5)),
                            ]),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Opacity(
            opacity: fade,
            child: Transform.translate(
              offset: Offset(d * 40, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (head.isNotEmpty)
                    Text(head, style: TextStyle(fontSize: 30, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -0.8, color: DP.ink)),
                  ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (r) => const LinearGradient(colors: [_green, _blue]).createShader(r),
                    child: Text(accent, style: const TextStyle(fontSize: 30, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -0.8, color: Colors.white)),
                  ),
                  const SizedBox(height: 10),
                  Text(data.description, style: DP.body.copyWith(color: DP.muted, height: 1.5)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Round gradient "next" button with a ring showing progress; on the last
/// slide it stretches into "Get started".
class _NextButton extends StatelessWidget {
  final double progress;
  final bool last;
  final VoidCallback onTap;
  const _NextButton({required this.progress, required this.last, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: last ? 'Get started' : 'Next',
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          height: 76,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (!last)
                TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (context, p, _) => CustomPaint(size: const Size(76, 76), painter: _RingPainter(p)),
                ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                width: last ? 176 : 60,
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: const LinearGradient(colors: [_green, _blue]),
                  boxShadow: [BoxShadow(color: _green.withValues(alpha: 0.4), blurRadius: 18, offset: const Offset(0, 8))],
                ),
                child: ExcludeSemantics(
                  child: ClipRect(
                    child: OverflowBox(
                      maxWidth: 200,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (last) ...[
                            const Text('Get started', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                            const SizedBox(width: 8),
                          ],
                          const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double p;
  _RingPainter(this.p);

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(2);
    canvas.drawArc(r, 0, 2 * math.pi, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = DP.muted.withValues(alpha: 0.2));
    canvas.drawArc(r, -math.pi / 2, 2 * math.pi * p, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(colors: [_green, _blue, _green]).createShader(r));
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.p != p;
}

// Page indicator pill.
class AnimatedDot extends StatelessWidget {
  final bool isActive;

  const AnimatedDot({super.key, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      margin: const EdgeInsets.only(right: 6),
      height: 8,
      width: isActive ? 28 : 8,
      decoration: BoxDecoration(
        gradient: isActive ? const LinearGradient(colors: [_green, _blue]) : null,
        color: isActive ? null : DP.muted.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(DP.rPill),
      ),
    );
  }
}
