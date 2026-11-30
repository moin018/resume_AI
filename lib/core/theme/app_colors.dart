import 'package:flutter/material.dart';

/// Navy / cobalt palette. Colour is used sparingly: navy for identity,
/// cobalt for actions, and a small set of tool colours for icon tiles.
class AppColors {
  AppColors._();

  // Core
  static const Color navyDeep = Color(0xFF071633);
  static const Color navy = Color(0xFF0A1F44);
  static const Color blue = Color(0xFF2563EB); // cobalt
  static const Color sky = Color(0xFF60A5FA);
  static const Color blueSoft = Color(0xFFE6EEFF);
  static const Color ice = Color(0xFFF1F5FF);

  // Surfaces
  static const Color background = Color(0xFFF6F8FC);
  static const Color surface = Colors.white;
  static const Color field = Color(0xFFEEF2FA);
  static const Color border = Color(0xFFE5EAF4);

  // Text
  static const Color text = Color(0xFF0B1B3B);
  static const Color textMuted = Color(0xFF5B6B86);

  // Status
  static const Color success = Color(0xFF0F8A5F);
  static const Color successSoft = Color(0xFFDDF5EA);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF1D6);
  static const Color danger = Color(0xFFC2273A);
  static const Color dangerSoft = Color(0xFFFDE4E7);

  // Tool colours (icon tiles only)
  static const Color violet = Color(0xFF7C3AED);
  static const Color teal = Color(0xFF0D9488);
  static const Color amber = Color(0xFFD97706);
  static const Color rose = Color(0xFFE11D48);
  static const Color indigo = Color(0xFF4F46E5);
  static const Color linkedin = Color(0xFF0A66C2);
}
