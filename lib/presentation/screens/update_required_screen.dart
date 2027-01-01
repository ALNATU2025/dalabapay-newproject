// lib/presentation/screens/update_required_screen.dart
// Shown when this version is too old to use. No way back: the only way on
// is to update.
import 'package:flutter/material.dart';

import '../../core/app_update.dart';
import '../../ui/ui.dart';

class UpdateRequiredScreen extends StatefulWidget {
  const UpdateRequiredScreen({super.key});

  @override
  State<UpdateRequiredScreen> createState() => _UpdateRequiredScreenState();
}

class _UpdateRequiredScreenState extends State<UpdateRequiredScreen> {
  bool _busy = false;

  Future<void> _update() async {
    setState(() => _busy = true);
    await AppUpdate.start();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  key: const ValueKey('update-required'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(color: DP.surface, borderRadius: BorderRadius.circular(28), border: Border.all(color: DP.border)),
                      child: const DPLogoMark(size: 60),
                    ),
                    const SizedBox(height: 26),
                    Text('Update required', style: DP.title.copyWith(fontSize: 24), textAlign: TextAlign.center),
                    const SizedBox(height: 10),
                    Text(AppUpdate.message, style: DP.body.copyWith(color: DP.muted, height: 1.45), textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text('You have version ${AppUpdate.version}.', style: DP.caption, textAlign: TextAlign.center),
                    const SizedBox(height: 26),
                    DPButton(label: 'Update now', loading: _busy, onPressed: _busy ? null : _update),
                    const SizedBox(height: 12),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(DPIcons.shield, size: 15, color: DP.green),
                      const SizedBox(width: 6),
                      Text('Your money and account are safe.', style: DP.caption),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
