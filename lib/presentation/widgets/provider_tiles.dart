// lib/presentation/widgets/provider_tiles.dart
// Provider logos as tappable tiles, three to a row (DStv, GOtv, StarTimes…):
// the logo on a white tile, the name under it, a green border and tick when
// chosen. Used on the Cable TV pages (Nigeria and Sierra Leone).
import 'package:flutter/material.dart';

import '../../ui/ui.dart';

class ProviderTile extends StatelessWidget {
  final String name;
  final bool selected;
  final VoidCallback onTap;
  const ProviderTile({super.key, required this.name, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final asset = DPAssets.providerFor(name);
    final fallback = Icon(DPIcons.tv, color: DP.navyIcon, size: 26);
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: Material(
        color: selected ? DP.green.withValues(alpha: DP.isDark ? 0.16 : 0.07) : DP.surface,
        borderRadius: BorderRadius.circular(DP.rXl),
        child: InkWell(
          borderRadius: BorderRadius.circular(DP.rXl),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DP.rXl),
              border: Border.all(color: selected ? DP.green : DP.border, width: selected ? 2.2 : 1),
              boxShadow: selected
                  ? [BoxShadow(color: DP.green.withValues(alpha: 0.16), blurRadius: 16, offset: const Offset(0, 6))]
                  : null,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: DP.isDark ? Colors.transparent : DP.borderSoft),
                      ),
                      child: asset == null
                          ? Center(child: fallback)
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: DPImage(asset, width: 44, height: 44, fallback: fallback),
                            ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: DP.bodyStrong.copyWith(fontSize: 13.5, color: selected ? DP.green : DP.ink),
                    ),
                  ],
                ),
                if (selected)
                  const Positioned(
                    right: -2,
                    top: -4,
                    child: Icon(Icons.check_circle_rounded, color: DP.green, size: 20),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tiles three to a row.
Widget providerGrid(List<Widget> tiles) => GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.95,
      padding: EdgeInsets.zero,
      children: tiles,
    );
