// lib/ui/dp_brand_panel.dart
// A card on a soft green → blue → violet gradient with the Dalabapay mark
// as a faint watermark. Used instead of plain white cards for the
// transaction history and receipts. Text keeps the normal ink colours.
import 'package:flutter/material.dart';

import 'dp_logo.dart';
import 'dp_tokens.dart';

class DPBrandPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Always the light version (for the shared receipt picture).
  final bool forceLight;

  /// Size of the watermark mark.
  final double markSize;

  const DPBrandPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.forceLight = false,
    this.markSize = 150,
  });

  static const lightColors = [Color(0xFFE6FAF1), Color(0xFFE8F0FF), Color(0xFFF1EBFF)];
  static const darkColors = [Color(0xFF0E2128), Color(0xFF0D1733), Color(0xFF171233)];

  @override
  Widget build(BuildContext context) {
    final dark = !forceLight && DP.isDark;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark ? darkColors : lightColors,
        ),
        border: Border.all(color: dark ? Colors.white.withValues(alpha: 0.08) : Colors.white),
        boxShadow: dark
            ? null
            : [BoxShadow(color: const Color(0xFF15368A).withValues(alpha: 0.08), blurRadius: 22, offset: const Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: [
            // Soft light in the top-right corner.
            Positioned(
              right: -60,
              top: -60,
              child: IgnorePointer(
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      const Color(0xFF10B981).withValues(alpha: dark ? 0.18 : 0.16),
                      const Color(0x0010B981),
                    ]),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -markSize * 0.18,
              bottom: -markSize * 0.16,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: -0.18,
                  child: Opacity(opacity: dark ? 0.08 : 0.07, child: DPLogoMark(size: markSize)),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Same look as [DPBrandPanel] as a plain decoration (gradient + logo
/// watermark), for long lists painted with DecoratedSliver.
BoxDecoration dpBrandDecoration({double radius = 22}) {
  final dark = DP.isDark;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: dark ? DPBrandPanel.darkColors : DPBrandPanel.lightColors,
    ),
    border: Border.all(color: dark ? Colors.white.withValues(alpha: 0.08) : Colors.white),
    image: DecorationImage(
      image: const AssetImage(DPAssets.mark),
      alignment: const Alignment(1.15, 0.92),
      scale: 2.4,
      opacity: dark ? 0.08 : 0.07,
    ),
  );
}
