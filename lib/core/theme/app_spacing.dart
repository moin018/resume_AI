import 'package:flutter/widgets.dart';

/// One spacing scale so every screen lines up (multiples of 4),
/// plus radii that step up with the importance of a surface.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  // Radii: inputs/buttons < cards < hero surfaces
  static const double radius = 16;
  static const double radiusCard = 20;
  static const double radiusHero = 28;
  static const double maxContentWidth = 720;

  static const EdgeInsets screen = EdgeInsets.all(lg);
  static const SizedBox gapXs = SizedBox(height: xs, width: xs);
  static const SizedBox gapSm = SizedBox(height: sm, width: sm);
  static const SizedBox gapMd = SizedBox(height: md, width: md);
  static const SizedBox gapLg = SizedBox(height: lg, width: lg);
  static const SizedBox gapXl = SizedBox(height: xl, width: xl);
}
