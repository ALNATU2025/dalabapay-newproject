// lib/ui/dp_style.dart
// Which look the app's shared pieces use. "E1" is the new style (flowing
// blue-green gradients, glowing edge, gradient buttons) — switched on for
// Sierra Leone accounts first; Nigeria keeps the current look until it's
// approved.
import 'package:flutter/material.dart';

class DPStyle {
  DPStyle._();

  /// Set by the dashboard from the signed-in account.
  static bool e1 = false;

  /// The flowing wallet-card colours.
  static const flow = [Color(0xFF15368A), Color(0xFF1D4ED8), Color(0xFF0E7490), Color(0xFF0F766E), Color(0xFF079A68)];

  /// Green → blue, for primary buttons.
  static const button = LinearGradient(colors: [Color(0xFF079A68), Color(0xFF15368A)]);
}
