// lib/presentation/widgets/offers.dart
// Offers set in Admin → Offers (GET /api/offers):
//   OfferStrip   – thin green line at the top of a service screen
//   PromoBanners – small swipeable banners with dots
//   maybeShowPromoPopup – the Home pop-up: a picture, or an icon and text,
//                         floating over the dimmed screen (no card behind)
// Plus building blocks for the service screens: AmountTile, MoreForYou and
// PayBar.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/api/api.dart';
import '../../core/format.dart';
import '../../ui/ui.dart';

/// Offers for this account, kept for two minutes.
class Offers {
  Offers._();
  static final Offers instance = Offers._();

  final ValueNotifier<Map<String, dynamic>> data = ValueNotifier(const {});
  DateTime? _at;
  Future<void>? _loading;

  Future<void> load({bool force = false}) {
    if (!force && _at != null && DateTime.now().difference(_at!) < const Duration(minutes: 2)) {
      return Future.value();
    }
    return _loading ??= _fetch().whenComplete(() => _loading = null);
  }

  Future<void> _fetch() async {
    try {
      data.value = asMap(await api.get('/api/offers'));
      _at = DateTime.now();
    } catch (_) {
      // Offers are extras: a failed load shows none.
    }
  }

  /// Forget the cache (tests, sign-out, after Admin saves).
  void reset() {
    _at = null;
    data.value = const {};
  }

  Map<String, dynamic>? strip(String screen) {
    final s = asMap(data.value['strips'])[screen];
    return s is Map && str(s['text']).isNotEmpty ? s.cast<String, dynamic>() : null;
  }

  List<Map<String, dynamic>> banners(String screen) => [
        for (final b in asList(data.value['banners']))
          if (b is Map && (b['screens'] is List) && (b['screens'] as List).contains(screen)) b.cast<String, dynamic>(),
      ];

  Map<String, dynamic>? get popup {
    final p = data.value['popup'];
    return p is Map ? p.cast<String, dynamic>() : null;
  }
}

String offerImageUrl(String id) => '${ApiConfig.baseUrl}/api/offers/images/$id';

IconData offerIcon(String name) => switch (name) {
      'bolt' => Icons.bolt_rounded,
      'tv' => Icons.live_tv_rounded,
      'phone' => Icons.phone_iphone_rounded,
      'wifi' => Icons.wifi_rounded,
      'send' => Icons.send_rounded,
      'wallet' => Icons.account_balance_wallet_rounded,
      'star' => Icons.star_rounded,
      'percent' => Icons.percent_rounded,
      'party' => Icons.celebration_rounded,
      _ => Icons.card_giftcard_rounded,
    };

List<Color> offerTone(String tone) => switch (tone) {
      'green' => const [Color(0xFF079A68), Color(0xFF0E2766)],
      'purple' => const [Color(0xFF6A4BD8), Color(0xFF15368A)],
      'orange' => const [Color(0xFFE8833A), Color(0xFFB4561A)],
      'blue' => const [Color(0xFF0B4FA8), Color(0xFF0E2766)],
      _ => const [Color(0xFF0E2766), Color(0xFF079A68)],
    };

void _open(BuildContext context, String route) {
  if (route.isEmpty) return;
  Navigator.pushNamed(context, route);
}

/// Loads offers once and rebuilds when they arrive.
class _OffersBuilder extends StatefulWidget {
  final Widget Function(BuildContext) builder;
  const _OffersBuilder({required this.builder});

  @override
  State<_OffersBuilder> createState() => _OffersBuilderState();
}

class _OffersBuilderState extends State<_OffersBuilder> {
  @override
  void initState() {
    super.initState();
    Offers.instance.load();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Map<String, dynamic>>(
        valueListenable: Offers.instance.data,
        builder: (context, _, __) => widget.builder(context),
      );
}

/// Thin offer line at the top of a screen (nothing when none is set).
class OfferStrip extends StatelessWidget {
  final String screen;
  final EdgeInsets margin;
  const OfferStrip(this.screen, {super.key, this.margin = const EdgeInsets.only(bottom: 12)});

  @override
  Widget build(BuildContext context) {
    return _OffersBuilder(builder: (context) {
      final s = Offers.instance.strip(screen);
      if (s == null) return const SizedBox.shrink();
      final route = str(s['route']);
      final fg = DP.isDark ? const Color(0xFF7CF0C1) : const Color(0xFF05704C);
      return Padding(
        padding: margin,
        child: Material(
          color: DP.green.withValues(alpha: DP.isDark ? 0.18 : 0.10),
          borderRadius: BorderRadius.circular(DP.rMd),
          child: InkWell(
            key: ValueKey('offer-strip-$screen'),
            borderRadius: BorderRadius.circular(DP.rMd),
            onTap: route.isEmpty ? null : () => _open(context, route),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(children: [
                Icon(Icons.card_giftcard_rounded, size: 16, color: fg),
                const SizedBox(width: 8),
                Expanded(child: Text(str(s['text']), style: DP.caption.copyWith(color: fg, fontWeight: FontWeight.w600))),
                if (route.isNotEmpty) Icon(Icons.chevron_right_rounded, size: 18, color: fg),
              ]),
            ),
          ),
        ),
      );
    });
  }
}

/// Small swipeable banners for a screen (nothing when none is set).
class PromoBanners extends StatefulWidget {
  final String screen;
  final EdgeInsets margin;
  const PromoBanners(this.screen, {super.key, this.margin = const EdgeInsets.symmetric(vertical: 8)});

  @override
  State<PromoBanners> createState() => _PromoBannersState();
}

class _PromoBannersState extends State<PromoBanners> {
  final _page = PageController();
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      final n = Offers.instance.banners(widget.screen).length;
      if (n < 2 || !_page.hasClients) return;
      _page.animateToPage((_index + 1) % n, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _OffersBuilder(builder: (context) {
      final list = Offers.instance.banners(widget.screen);
      if (list.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: widget.margin,
        child: SizedBox(
          height: 112,
          child: Stack(children: [
            PageView.builder(
              controller: _page,
              itemCount: list.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => BannerPreview(list[i]),
            ),
            if (list.length > 1)
              Positioned(
                right: 16,
                bottom: 10,
                child: Row(children: [
                  for (var i = 0; i < list.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(left: 4),
                      width: i == _index % list.length ? 14 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: i == _index % list.length ? 1 : 0.5),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ]),
              ),
          ]),
        ),
      );
    });
  }
}

/// One banner as customers see it (also the Admin preview).
class BannerPreview extends StatelessWidget {
  final Map<String, dynamic> b;
  const BannerPreview(this.b, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = offerTone(str(b['tone']));
    final imageId = str(b['imageId']);
    final route = str(b['route']);
    final cta = str(b['cta']);
    return GestureDetector(
      key: ValueKey('banner-${str(b['id'])}'),
      onTap: route.isEmpty ? null : () => _open(context, route),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(DP.rXl),
          gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        clipBehavior: Clip.antiAlias,
        child: imageId.isNotEmpty
            // A picture banner is the picture itself.
            ? Image.network(offerImageUrl(imageId), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink())
            : Stack(children: [
                Positioned(
                  right: 14,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 5),
                      ),
                      child: Icon(offerIcon(str(b['icon'])), color: Colors.white, size: 28),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 96, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (str(b['subtitle']).isNotEmpty)
                      Text(str(b['subtitle']).toUpperCase(),
                          style: const TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                    const SizedBox(height: 3),
                    Text(str(b['title']),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700, height: 1.2)),
                    const Spacer(),
                    if (cta.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(DP.rPill)),
                        child: Text(cta, style: TextStyle(color: colors.first, fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                  ]),
                ),
              ]),
      ),
    );
  }
}

// ── Home pop-up ─────────────────────────────────────────────

const _seenKey = 'promo_popup_seen';
FlutterSecureStorage _store = const FlutterSecureStorage();

/// For tests: an in-memory store.
void usePopupStore(FlutterSecureStorage s) => _store = s;

/// Shows the Home pop-up once a day per offer (after the offers load).
Future<void> maybeShowPromoPopup(BuildContext context) async {
  await Offers.instance.load();
  final p = Offers.instance.popup;
  if (p == null || !context.mounted) return;
  final today = DateTime.now().toIso8601String().substring(0, 10);
  final tag = '${str(p['id'])}|$today';
  try {
    if (await _store.read(key: _seenKey) == tag) return;
    await _store.write(key: _seenKey, value: tag);
  } catch (_) {}
  if (!context.mounted) return;
  await showPromoPopup(context, p);
}

Future<void> showPromoPopup(BuildContext context, Map<String, dynamic> p) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black.withValues(alpha: 0.72),
    transitionDuration: const Duration(milliseconds: 280),
    transitionBuilder: (_, a, __, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)), child: child),
    ),
    pageBuilder: (ctx, _, __) => PromoPopupView(p),
  );
}

/// The pop-up itself: no card or panel behind it — just the picture, or an
/// icon with the words, then the button and a round close.
class PromoPopupView extends StatelessWidget {
  final Map<String, dynamic> p;
  const PromoPopupView(this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final imageId = str(p['imageId']);
    final route = str(p['route']);
    final label = str(p['buttonLabel']).isEmpty ? (route.isEmpty ? 'OK' : 'Open') : str(p['buttonLabel']);
    void go() {
      Navigator.of(context).pop();
      if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
    }

    return SafeArea(
      child: Center(
        child: Material(
          type: MaterialType.transparency,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                key: const ValueKey('promo-popup'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (imageId.isNotEmpty)
                    GestureDetector(
                      onTap: go,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.network(
                          offerImageUrl(imageId),
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => _iconAndText(),
                        ),
                      ),
                    )
                  else
                    _iconAndText(),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [DP.green, DP.navy]),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: TextButton(
                        onPressed: go,
                        style: TextButton.styleFrom(foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Semantics(
                    button: true,
                    label: 'Close',
                    child: InkResponse(
                      onTap: () => Navigator.of(context).pop(),
                      radius: 28,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white70, width: 2)),
                        child: const Icon(Icons.close_rounded, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconAndText() {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 108,
        height: 108,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(colors: [Color(0xFF7CF0C1), DP.green], begin: Alignment.topLeft, end: Alignment.bottomRight),
          boxShadow: [BoxShadow(color: DP.green.withValues(alpha: 0.55), blurRadius: 40, spreadRadius: 4)],
        ),
        child: Icon(offerIcon(str(p['icon'])), color: Colors.white, size: 54),
      ),
      const SizedBox(height: 22),
      Text(str(p['title']),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.15)),
      if (str(p['message']).isNotEmpty) ...[
        const SizedBox(height: 10),
        Text(str(p['message']), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.4)),
      ],
    ]);
  }
}

// ── Building blocks for service screens ─────────────────────

/// An amount or plan tile with an optional small tag on top ("Popular").
class AmountTile extends StatelessWidget {
  final String main;
  final String? sub;
  final String? price;
  final String? tag;
  final Color tagColor;
  final bool selected;
  final VoidCallback onTap;
  const AmountTile({
    super.key,
    required this.main,
    this.sub,
    this.price,
    this.tag,
    this.tagColor = DP.green,
    this.selected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DP.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DP.rLg),
        side: BorderSide(color: selected ? DP.green : DP.border, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(DP.rLg),
        onTap: onTap,
        child: Stack(clipBehavior: Clip.none, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 18, 6, 10),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(main, style: DP.title.copyWith(fontSize: 18, fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()])),
                ),
                if (sub != null && sub!.isNotEmpty) Text(sub!, maxLines: 1, overflow: TextOverflow.ellipsis, style: DP.caption.copyWith(fontSize: 11)),
                if (price != null && price!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(price!, style: DP.caption.copyWith(color: DP.navyInk, fontWeight: FontWeight.w700)),
                  ),
              ]),
            ),
          ),
          if (tag != null && tag!.isNotEmpty)
            Positioned(
              top: -1,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: tagColor,
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                  ),
                  child: Text(tag!, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class MoreItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String route;
  const MoreItem(this.title, this.subtitle, this.icon, this.color, this.route);
}

/// "More for you": three shortcut cards.
class MoreForYou extends StatelessWidget {
  final List<MoreItem> items;
  const MoreForYou(this.items, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const SizedBox(width: 10),
        Expanded(
          child: Material(
            color: DP.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DP.rXl), side: BorderSide(color: DP.border)),
            child: InkWell(
              borderRadius: BorderRadius.circular(DP.rXl),
              onTap: () => Navigator.pushNamed(context, items[i].route),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(color: items[i].color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                    child: Icon(items[i].icon, size: 18, color: items[i].color),
                  ),
                  const SizedBox(height: 8),
                  Text(items[i].title, style: DP.bodyStrong.copyWith(fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(items[i].subtitle, maxLines: 2, style: DP.caption.copyWith(fontSize: 11)),
                ]),
              ),
            ),
          ),
        ),
      ],
    ]);
  }
}

/// Bottom bar: "You pay ₦1,000" and the main button.
class PayBar extends StatelessWidget {
  final String total;
  final String label;
  final VoidCallback? onPressed;
  final String caption;
  const PayBar({super.key, required this.total, required this.label, required this.onPressed, this.caption = 'You pay'});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: DP.surface, border: Border(top: BorderSide(color: DP.border))),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.of(context).padding.bottom),
      child: Row(children: [
        Expanded(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(caption, style: DP.caption.copyWith(fontSize: 11)),
            Text(total, key: const ValueKey('paybar-total'), style: DP.title.copyWith(fontSize: 20, fontWeight: FontWeight.w800)),
          ]),
        ),
        SizedBox(
          height: 50,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: onPressed == null ? null : const LinearGradient(colors: [DP.green, DP.navy]),
              color: onPressed == null ? DP.faint : null,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextButton(
              onPressed: onPressed,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 26),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Section heading with an optional link on the right.
class OfferSection extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const OfferSection(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Row(children: [
        Expanded(child: Text(title, style: DP.section)),
        if (action != null)
          GestureDetector(onTap: onAction, child: Text(action!, style: DP.caption.copyWith(color: DP.navyInk, fontWeight: FontWeight.w700))),
      ]),
    );
  }
}
