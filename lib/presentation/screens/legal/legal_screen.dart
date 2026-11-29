// lib/presentation/screens/legal/legal_screen.dart
// Privacy Policy (/privacy) and Terms & Conditions (/terms).
import 'package:flutter/material.dart';

import '../../../ui/ui.dart';
import 'legal_content.dart';

class LegalScreen extends StatelessWidget {
  final LegalDoc doc;
  const LegalScreen({super.key, required this.doc});

  const LegalScreen.privacy({super.key}) : doc = kPrivacyPolicy;
  const LegalScreen.terms({super.key}) : doc = kTermsAndConditions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            DPTopBar(title: doc.title),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    children: [
                      DPBrandPanel(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const DPWordmark(height: 24),
                            const SizedBox(height: 12),
                            Text(doc.title, style: DP.title.copyWith(fontSize: 24, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text('Last updated: $kLegalUpdated', style: DP.caption),
                            const SizedBox(height: 12),
                            SelectableText(doc.intro, style: DP.body.copyWith(height: 1.55)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (final s in doc.sections) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                          child: Text(s.heading, style: DP.bodyStrong.copyWith(fontSize: 16)),
                        ),
                        for (final p in s.body)
                          Padding(
                            padding: EdgeInsets.fromLTRB(p.startsWith('• ') ? 14 : 4, 3, 4, 3),
                            child: SelectableText(p, style: DP.body.copyWith(color: DP.inkSoft, height: 1.55)),
                          ),
                      ],
                    ],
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
