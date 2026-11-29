// lib/presentation/screens/legal/legal_screen.dart
// Privacy Policy (/privacy) and Terms & Conditions (/terms). Open to
// everyone, signed in or not, so the website links work (Play Store needs
// a public privacy policy link).
import 'package:flutter/material.dart';

import '../../../core/legal.dart';
import '../../../ui/ui.dart';

class LegalScreen extends StatelessWidget {
  final LegalDoc doc;
  const LegalScreen({super.key, required this.doc});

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
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const DPWordmark(height: 24),
                            const SizedBox(height: 12),
                            Text(doc.title, style: DP.title.copyWith(fontSize: 24, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text('Last updated ${doc.updated}', style: DP.caption),
                            const SizedBox(height: 12),
                            Text(doc.intro, style: DP.body.copyWith(height: 1.55)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (final s in doc.sections)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: DPBrandPanel(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                            markSize: 90,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.heading, style: DP.bodyStrong.copyWith(fontSize: 16)),
                                const SizedBox(height: 8),
                                SelectableText(s.body, style: DP.body.copyWith(color: DP.inkSoft, height: 1.6)),
                              ],
                            ),
                          ),
                        ),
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
