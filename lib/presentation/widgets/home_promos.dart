// lib/presentation/widgets/home_promos.dart
// Small, lively banners for the Home screen:
//   HomeSlideshow – compact slides that change every few seconds, each with
//                   a floating service illustration, a story-style progress
//                   line, and words that slide in. Banners set in
//                   Admin → Offers for "Home" come first.
//   HomeMiniCards – two small promo cards side by side.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../ui/ui.dart';
import 'offers.dart';

class HomeSlide {
  final String tag;
  final String title;
  final String subtitle;
  final String image;
  final List<Color> colors;
  final String route;
  const HomeSlide({
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.colors,
    required this.route,
  });
}

const _green = [Color(0xFF064E3B), Color(0xFF10B981)];
const _blue = [Color(0xFF0B2A6B), Color(0xFF2563EB)];
const _orange = [Color(0xFF7C2D12), Color(0xFFF97316)];
const _purple = [Color(0xFF3B0764), Color(0xFF8B5CF6)];
const _teal = [Color(0xFF083344), Color(0xFF06B6D4)];
const _rose = [Color(0xFF4C0519), Color(0xFFE11D48)];

const nigeriaSlides = [
  HomeSlide(tag: 'Data', title: 'Stay online for less', subtitle: 'Daily, weekly & monthly bundles', image: 'assets/images/svc_data.png', colors: _blue, route: '/data'),
  HomeSlide(tag: 'Electricity', title: 'Lights on in seconds', subtitle: 'Prepaid tokens for every DisCo', image: 'assets/images/svc_electricity.png', colors: _orange, route: '/electricity'),
  HomeSlide(tag: 'Cable TV', title: 'Never miss the match', subtitle: 'DStv, GOtv & StarTimes', image: 'assets/images/svc_tv.png', colors: _purple, route: '/cable'),
  HomeSlide(tag: 'Airtime', title: 'Top up any network', subtitle: 'MTN, Airtel, Glo & 9mobile', image: 'assets/images/svc_airtime.png', colors: _green, route: '/airtime'),
  HomeSlide(tag: 'Abroad', title: 'Call home, anywhere', subtitle: 'Airtime to 150+ countries', image: 'assets/images/svc_international.png', colors: _teal, route: '/international-airtime'),
];

const sierraLeoneSlides = [
  HomeSlide(tag: 'Add money', title: 'Fund in seconds', subtitle: 'Orange Money, Afrimoney & QMoney', image: 'assets/images/svc_add_money.png', colors: _orange, route: '/wallet'),
  HomeSlide(tag: 'Airtime', title: 'Top up any network', subtitle: 'Orange, Africell & Qcell', image: 'assets/images/svc_airtime.png', colors: _green, route: '/sl/airtime'),
  HomeSlide(tag: 'EDSA', title: 'Lights on in seconds', subtitle: 'Prepaid tokens, no queues', image: 'assets/images/svc_electricity.png', colors: _blue, route: '/sl/electricity'),
  HomeSlide(tag: 'Cable TV', title: 'Never miss your shows', subtitle: 'DStv & StarTimes in Leones', image: 'assets/images/svc_tv.png', colors: _purple, route: '/sl/cable'),
  HomeSlide(tag: 'Withdraw', title: 'Cash out in a minute', subtitle: 'To mobile money or your bank', image: 'assets/images/svc_send_money.png', colors: _rose, route: '/sl/withdraw'),
];

class HomeSlideshow extends StatefulWidget {
  final List<HomeSlide> slides;
  final ValueChanged<String> onOpen;
  const HomeSlideshow({super.key, required this.slides, required this.onOpen});

  @override
  State<HomeSlideshow> createState() => _HomeSlideshowState();
}

class _HomeSlideshowState extends State<HomeSlideshow> with TickerProviderStateMixin {
  static const _every = Duration(milliseconds: 4200);
  final _page = PageController(viewportFraction: 0.92);
  // Drives the story-style progress line and moves to the next slide.
  late final AnimationController _progress = AnimationController(vsync: this, duration: _every)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _next();
    });
  // Gentle float of the illustrations.
  late final AnimationController _float = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  int _index = 0;

  @override
  void initState() {
    super.initState();
    Offers.instance.load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || DPMotion.reduced(context)) return;
      _float.repeat(reverse: true);
      _progress.forward();
    });
  }

  @override
  void dispose() {
    _progress.dispose();
    _float.dispose();
    _page.dispose();
    super.dispose();
  }

  int get _count => Offers.instance.banners('home').length + widget.slides.length;

  void _next() {
    if (!mounted || !_page.hasClients || _count < 2) return;
    _page.animateToPage((_index + 1) % _count, duration: const Duration(milliseconds: 520), curve: Curves.easeInOutCubic);
  }

  void _onPage(int i) {
    setState(() => _index = i);
    if (!DPMotion.reduced(context)) _progress.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Map<String, dynamic>>(
      valueListenable: Offers.instance.data,
      builder: (context, _, __) {
        final admin = Offers.instance.banners('home');
        final total = admin.length + widget.slides.length;
        return Column(
          key: const ValueKey('home-slideshow'),
          children: [
            SizedBox(
              height: 118,
              child: PageView.builder(
                controller: _page,
                itemCount: total,
                onPageChanged: _onPage,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: i < admin.length
                      ? BannerPreview(admin[i])
                      : _SlideCard(
                          slide: widget.slides[i - admin.length],
                          float: _float,
                          active: i == _index,
                          onTap: () => widget.onOpen(widget.slides[i - admin.length].route),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Story-style progress: the current one fills up.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < total; i++)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 22 : 6,
                    height: 5,
                    decoration: BoxDecoration(color: DP.border, borderRadius: BorderRadius.circular(3)),
                    alignment: Alignment.centerLeft,
                    child: i == _index
                        ? AnimatedBuilder(
                            animation: _progress,
                            builder: (_, __) => FractionallySizedBox(
                              widthFactor: DPMotion.reduced(context) ? 1 : _progress.value.clamp(0.05, 1.0),
                              child: Container(decoration: BoxDecoration(color: DP.green, borderRadius: BorderRadius.circular(3))),
                            ),
                          )
                        : null,
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _SlideCard extends StatelessWidget {
  final HomeSlide slide;
  final Animation<double> float;
  final bool active;
  final VoidCallback onTap;
  const _SlideCard({required this.slide, required this.float, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${slide.title}. ${slide.subtitle}',
      child: GestureDetector(
        key: ValueKey('slide-${slide.route}'),
        onTap: onTap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(colors: slide.colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: Stack(
            children: [
              // Soft circles for depth.
              Positioned(right: -30, top: -40, child: _glow(140, 0.10)),
              Positioned(right: 60, bottom: -50, child: _glow(100, 0.07)),
              // Floating illustration.
              Positioned(
                right: 10,
                top: 0,
                bottom: 0,
                child: AnimatedBuilder(
                  animation: float,
                  builder: (_, child) {
                    final t = Curves.easeInOut.transform(float.value);
                    return Transform.translate(
                      offset: Offset(0, -5 + 10 * t),
                      child: Transform.rotate(angle: (t - 0.5) * 0.08, child: child),
                    );
                  },
                  child: Center(
                    child: AnimatedScale(
                      scale: active ? 1 : 0.8,
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutBack,
                      child: Image.asset(slide.image, width: 92, height: 92, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox(width: 92)),
                    ),
                  ),
                ),
              ),
              // Words slide in when the slide comes into view.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 110, 12),
                child: AnimatedSlide(
                  offset: active ? Offset.zero : const Offset(-0.08, 0),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: active ? 1 : 0.55,
                    duration: const Duration(milliseconds: 400),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(DP.rPill)),
                          child: Text(slide.tag.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.7)),
                        ),
                        const SizedBox(height: 6),
                        Text(slide.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800, height: 1.15)),
                        const SizedBox(height: 2),
                        Text(slide.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5)),
                        const Spacer(),
                        const Row(children: [
                          Text('Try it', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                          SizedBox(width: 2),
                          Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 14),
                        ]),
                      ],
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

  Widget _glow(double size, double a) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: a)),
      );
}

/// Two small promo cards side by side (with a gentle shine sweeping over).
class HomeMiniCards extends StatefulWidget {
  final List<(String title, String subtitle, String image, Color color, String route)> cards;
  final ValueChanged<String> onOpen;
  const HomeMiniCards({super.key, required this.cards, required this.onOpen});

  @override
  State<HomeMiniCards> createState() => _HomeMiniCardsState();
}

class _HomeMiniCardsState extends State<HomeMiniCards> with SingleTickerProviderStateMixin {
  late final AnimationController _shine = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !DPMotion.reduced(context)) _shine.repeat();
    });
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const ValueKey('home-mini-cards'),
      children: [
        for (var i = 0; i < widget.cards.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: _card(widget.cards[i], i)),
        ],
      ],
    );
  }

  Widget _card((String, String, String, Color, String) c, int i) {
    final (title, subtitle, image, color, route) = c;
    return Material(
      color: DP.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: color.withValues(alpha: 0.35))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('mini-$route'),
        onTap: () => widget.onOpen(route),
        child: Stack(children: [
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: color.withValues(alpha: DP.isDark ? 0.16 : 0.08)))),
          // Shine sweeping across, staggered per card.
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _shine,
              builder: (_, __) {
                final t = (_shine.value + i * 0.5) % 1.0;
                return FractionalTranslation(
                  translation: Offset(-1.2 + 2.4 * t, 0),
                  child: Transform.rotate(
                    angle: math.pi / 8,
                    child: Container(
                      width: 30,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: DP.isDark ? 0.08 : 0.5), Colors.white.withValues(alpha: 0)]),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, maxLines: 2, style: DP.bodyStrong.copyWith(fontSize: 13.5, height: 1.2)),
                  const SizedBox(height: 3),
                  Text(subtitle, maxLines: 2, style: DP.caption.copyWith(fontSize: 11)),
                ]),
              ),
              Image.asset(image, width: 46, height: 46, errorBuilder: (_, __, ___) => const SizedBox(width: 46)),
            ]),
          ),
        ]),
      ),
    );
  }
}
