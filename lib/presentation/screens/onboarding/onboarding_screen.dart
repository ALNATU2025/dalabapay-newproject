// lib/presentation/screens/onboarding/onboarding_screen.dart
// Three slides, each a soft tinted page: headline (second line in the
// slide's colour) and a short line at the top, a photo filling the lower
// part and fading into the page, then "Get started", "Log in", the dots and
// the terms line over the bottom of the photo.
//   1 Cable TV – family on the sofa
//   2 Data     – friends excited over a phone and tablet
//   3 Rewards  – earning on every bill
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/api/api.dart';
import '../../../ui/ui.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class OnboardingData {
  final String image;
  final Alignment focus;
  final IconData icon;
  final String line1;
  final String line2;
  final String description;
  final Color accent;
  final Color tint;
  final Color tintDark;

  const OnboardingData({
    required this.image,
    required this.focus,
    required this.icon,
    required this.line1,
    required this.line2,
    required this.description,
    required this.accent,
    required this.tint,
    required this.tintDark,
  });
}

const onboardingSlides = [
  OnboardingData(
    image: 'assets/images/onboarding_tv.jpg',
    focus: Alignment(-0.35, 0),
    icon: Icons.live_tv_rounded,
    line1: 'Never miss',
    line2: 'a family moment',
    description: 'Renew DStv, GOtv and StarTimes in seconds — any time, day or night.',
    accent: Color(0xFF2563EB),
    tint: Color(0xFFE8F0FF),
    tintDark: Color(0xFF0B1833),
  ),
  OnboardingData(
    image: 'assets/images/onboarding_data.jpg',
    focus: Alignment(0, -0.2),
    icon: Icons.wifi_rounded,
    line1: 'Stay connected,',
    line2: 'data for less',
    description: 'Airtime and data for every network, delivered instantly from your wallet.',
    accent: Color(0xFF079A68),
    tint: Color(0xFFE4F7EE),
    tintDark: Color(0xFF062A20),
  ),
  OnboardingData(
    image: 'assets/images/onboarding_rewards.jpg',
    focus: Alignment(0, -0.35),
    icon: Icons.card_giftcard_rounded,
    line1: 'Pay your bills,',
    line2: 'earn as you pay',
    description: 'Get commission on every bill and rewards when friends join with your code.',
    accent: Color(0xFFE8833A),
    tint: Color(0xFFFFF1E4),
    tintDark: Color(0xFF2B1707),
  ),
];

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _index = 0;
  final PageController _page = PageController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final d in onboardingSlides) {
      precacheImage(AssetImage(d.image), context, onError: (_, __) {});
    }
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _finish(String route) {
    api.setFlag('onboarded');
    Navigator.pushReplacementNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    final slide = onboardingSlides[_index];
    final dark = DP.isDark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 450),
      color: dark ? slide.tintDark : slide.tint,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            PageView.builder(
              key: const ValueKey('onboarding-pages'),
              controller: _page,
              itemCount: onboardingSlides.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => _Slide(data: onboardingSlides[i], page: _page, index: i),
            ),
            // Skip, top right.
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 10, 16, 0),
                  child: TextButton(
                    key: const ValueKey('onboarding-skip'),
                    onPressed: () => _finish('/login'),
                    style: TextButton.styleFrom(
                      backgroundColor: DP.surface.withValues(alpha: 0.85),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      minimumSize: const Size(0, 36),
                    ),
                    child: Text('Skip', style: TextStyle(color: DP.ink, fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                ),
              ),
            ),
            // Bottom: Get started, Log in, dots, terms — over the photo.
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _GetStarted(accent: slide.accent, onTap: () => _finish('/register')),
                        const SizedBox(height: 14),
                        Text.rich(
                          TextSpan(
                            style: const TextStyle(color: Colors.white, fontSize: 13.5),
                            children: [
                              const TextSpan(text: 'Already have an account? '),
                              TextSpan(
                                text: 'Log in',
                                style: const TextStyle(fontWeight: FontWeight.w800, decoration: TextDecoration.underline, decorationColor: Colors.white),
                                recognizer: TapGestureRecognizer()..onTap = () => _finish('/login'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < onboardingSlides.length; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: i == _index ? 22 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: i == _index ? Colors.white : Colors.white.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text.rich(
                          TextSpan(
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5, height: 1.4),
                            children: [
                              const TextSpan(text: 'By continuing you agree to our '),
                              TextSpan(
                                text: 'Terms',
                                style: const TextStyle(decoration: TextDecoration.underline, decorationColor: Colors.white),
                                recognizer: TapGestureRecognizer()..onTap = () => Navigator.pushNamed(context, '/terms'),
                              ),
                              const TextSpan(text: ' and '),
                              TextSpan(
                                text: 'Privacy Policy',
                                style: const TextStyle(decoration: TextDecoration.underline, decorationColor: Colors.white),
                                recognizer: TapGestureRecognizer()..onTap = () => Navigator.pushNamed(context, '/privacy'),
                              ),
                              const TextSpan(text: '.'),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One slide: words at the top, the photo filling the rest and fading into
/// the page at its top edge and darkening at the bottom for the buttons.
class _Slide extends StatelessWidget {
  final OnboardingData data;
  final PageController page;
  final int index;
  const _Slide({required this.data, required this.page, required this.index});

  @override
  Widget build(BuildContext context) {
    final tint = DP.isDark ? data.tintDark : data.tint;
    return AnimatedBuilder(
      animation: page,
      builder: (context, _) {
        final p = page.hasClients && page.position.haveDimensions ? (page.page ?? 0) : 0.0;
        final delta = (index - p).clamp(-1.0, 1.0);
        return LayoutBuilder(builder: (context, c) {
          final photoTop = c.maxHeight * 0.34;
          return Stack(
            children: [
              // Photo (slight parallax), fading in from the page colour.
              Positioned(
                left: 0,
                right: 0,
                top: photoTop,
                bottom: 0,
                child: ClipRect(
                  child: Transform.translate(
                    offset: Offset(delta * 60, 0),
                    child: ShaderMask(
                      shaderCallback: (r) => const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black],
                        stops: [0, 0.22],
                      ).createShader(r),
                      blendMode: BlendMode.dstIn,
                      child: Image.asset(
                        data.image,
                        fit: BoxFit.cover,
                        alignment: data.focus,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (_, __, ___) => ColoredBox(color: tint),
                      ),
                    ),
                  ),
                ),
              ),
              // Darken the bottom so the white buttons and text read well.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: c.maxHeight * 0.38,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, const Color(0xFF06122E).withValues(alpha: 0.82)],
                    ),
                  ),
                ),
              ),
              // Words.
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(26, 64, 26, 0),
                  child: Opacity(
                    opacity: (1 - delta.abs() * 1.3).clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(delta * 40, 0),
                      child: Column(
                        key: ValueKey('onboarding-slide-$index'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(color: data.accent.withValues(alpha: 0.14), shape: BoxShape.circle),
                            child: Icon(data.icon, color: data.accent, size: 21),
                          ),
                          const SizedBox(height: 14),
                          Text(data.line1, style: TextStyle(color: DP.ink, fontSize: 30, fontWeight: FontWeight.w800, height: 1.12, letterSpacing: -0.6)),
                          Text(data.line2, style: TextStyle(color: data.accent, fontSize: 30, fontWeight: FontWeight.w800, height: 1.12, letterSpacing: -0.6)),
                          const SizedBox(height: 10),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 330),
                            child: Text(data.description, style: TextStyle(color: DP.muted, fontSize: 14.5, height: 1.45)),
                          ),
                          const SizedBox(height: 12),
                          Container(width: 28, height: 4, decoration: BoxDecoration(color: data.accent, borderRadius: BorderRadius.circular(2))),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        });
      },
    );
  }
}

class _GetStarted extends StatelessWidget {
  final Color accent;
  final VoidCallback onTap;
  const _GetStarted({required this.accent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Material(
        color: Colors.white,
        shape: const StadiumBorder(),
        elevation: 6,
        shadowColor: Colors.black26,
        child: InkWell(
          key: const ValueKey('onboarding-get-started'),
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(children: [
              const Spacer(),
              const Text('Get started', style: TextStyle(color: Color(0xFF10255A), fontSize: 16, fontWeight: FontWeight.w800)),
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Icon(Icons.arrow_forward_rounded, key: ValueKey(accent), color: accent),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
