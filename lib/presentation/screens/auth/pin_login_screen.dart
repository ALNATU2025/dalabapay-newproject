// lib/presentation/screens/auth/pin_login_screen.dart
// Opening the app with a saved login: the PIN unlocks it.
import 'package:flutter/material.dart';

import '../../../core/api/session.dart';
import '../../../ui/ui.dart';
import 'pin_unlock.dart';

class PinLoginScreen extends StatefulWidget {
  const PinLoginScreen({super.key});

  @override
  State<PinLoginScreen> createState() => _PinLoginScreenState();
}

class _PinLoginScreenState extends State<PinLoginScreen>
    with PinUnlock<PinLoginScreen> {
  @override
  void onUnlocked() =>
      Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (_) => false);

  @override
  Widget build(BuildContext context) {
    final user = Session.instance.user;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DPPinLayout(
        name: user?.fullName ?? '',
        photo: user?.avatarBytes,
        title: user?.firstName ?? 'there',
        subtitle: 'Enter your 6-digit PIN to unlock Dalabapay',
        filled: pin.length,
        error: error,
        checking: checking,
        onDigit: addDigit,
        onBackspace: removeDigit,
        footer: [
          DPTextLink(label: 'Log in with email or phone instead', color: DP.muted, onTap: logOut),
        ],
      ),
    );
  }
}
