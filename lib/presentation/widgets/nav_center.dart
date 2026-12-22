// lib/presentation/widgets/nav_center.dart
// The round button in the middle of the bottom menu: Send in Nigeria,
// Withdraw in Sierra Leone (where sending to other users is off for now).
import 'package:flutter/material.dart';

import '../../core/api/session.dart';
import '../../ui/ui.dart';

class NavCenter {
  NavCenter._();

  static bool get _sl => Session.instance.isSierraLeone;
  static String get label => _sl ? 'Withdraw' : 'Send';
  static IconData get icon => _sl ? Icons.north_east_rounded : Icons.send_rounded;
  static String get route => _sl ? '/sl/withdraw' : '/send-money';

  /// The bottom menu with the right middle button for the user's country.
  static DPBottomNav bar({
    required int index,
    required ValueChanged<int> onTap,
    required VoidCallback onCenter,
  }) =>
      DPBottomNav(
        index: index,
        items: kDPTabs,
        onTap: onTap,
        onCenter: onCenter,
        centerLabel: label,
        centerIcon: icon,
      );
}
