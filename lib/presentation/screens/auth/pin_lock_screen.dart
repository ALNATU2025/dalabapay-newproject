// lib/presentation/screens/auth/pin_lock_screen.dart
// The "app locked" screen shown when returning to the app.
import 'package:flutter/material.dart';

import '../../../core/api/session.dart';
import '../../../ui/ui.dart';
import 'pin_unlock.dart';

class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen>
    with PinUnlock<PinLockScreen> {
  @override
  void onUnlocked() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context, true);
    } else {
      Navigator.pushReplacementNamed(context, '/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Session.instance.user;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: DPPinLayout(
          name: user?.fullName ?? '',
          photo: user?.avatarBytes,
          title: user?.firstName ?? 'there',
          subtitle: 'Enter your 6-digit PIN to unlock',
          filled: pin.length,
          error: error,
          checking: checking,
          onDigit: addDigit,
          onBackspace: removeDigit,
          footer: [
            DPTextLink(label: 'Log out', color: DP.muted, onTap: logOut),
          ],
        ),
      ),
    );
  }
}
