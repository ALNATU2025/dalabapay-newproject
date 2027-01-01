// lib/presentation/widgets/support_banner.dart
// Dashboard banner with Aminata from customer care: tap to open the
// support chat.
import 'package:flutter/material.dart';

import '../../ui/ui.dart';

class SupportBanner extends StatelessWidget {
  final VoidCallback onTap;
  const SupportBanner({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final dark = DP.isDark;
    return Semantics(
      button: true,
      label: 'Chat with customer care',
      child: DPPressable(
        pressedScale: 0.97,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            // Full width of the screen, like the other banners.
            width: double.infinity,
            height: 150,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? const [Color(0xFF0B3B33), Color(0xFF12307A)]
                    : const [Color(0xFF079A68), Color(0xFF15368A)],
              ),
              boxShadow: [BoxShadow(color: const Color(0xFF15368A).withValues(alpha: 0.28), blurRadius: 22, offset: const Offset(0, 10))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                children: [
                  // Soft light behind her.
                  Positioned(
                    right: -30,
                    top: -40,
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [Colors.white.withValues(alpha: 0.28), Colors.white.withValues(alpha: 0)]),
                      ),
                    ),
                  ),
                  Positioned(
                    left: -20,
                    bottom: -30,
                    child: Opacity(opacity: 0.10, child: Transform.rotate(angle: -0.2, child: const DPLogoMark(size: 120))),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    top: 6,
                    child: ExcludeSemantics(
                      child: Image.asset(
                        'assets/images/support_agent.png',
                        fit: BoxFit.contain,
                        alignment: Alignment.bottomRight,
                        errorBuilder: (_, __, ___) => const SizedBox(),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 0, 16),
                    child: FractionallySizedBox(
                      widthFactor: 0.58,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(color: Color(0xFF6EE7B7), shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 6),
                            Text('We\'re online', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5, fontWeight: FontWeight.w700)),
                          ]),
                          const SizedBox(height: 6),
                          const Text(
                            'Need help?\nChat with us',
                            style: TextStyle(color: Colors.white, fontSize: 19, height: 1.15, fontWeight: FontWeight.w900, letterSpacing: -0.3),
                          ),
                          const SizedBox(height: 4),
                          Text('Replies in minutes, any time.', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.chat_bubble_rounded, size: 14, color: Color(0xFF15368A)),
                              SizedBox(width: 6),
                              Text('Start chat', style: TextStyle(color: Color(0xFF15368A), fontSize: 12.5, fontWeight: FontWeight.w800)),
                            ]),
                          ),
                        ],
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
}
