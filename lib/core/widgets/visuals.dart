import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Gradients used by the few "hero" surfaces.
class AppGradients {
  AppGradients._();

  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.navyDeep, Color(0xFF123273), Color(0xFF1D4ED8)],
    stops: [0.0, 0.6, 1.0],
  );

  /// Slightly darker shade of [c], for icon tiles.
  static LinearGradient tile(Color c) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(c, Colors.white, 0.18)!, Color.lerp(c, Colors.black, 0.22)!],
      );
}

/// Shadows: only hero surfaces get a strong one; ordinary cards stay flat with a hairline.
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> soft = [
    BoxShadow(color: Color(0x120A1F44), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static const List<BoxShadow> hero = [
    BoxShadow(color: Color(0x400A1F44), blurRadius: 36, offset: Offset(0, 18)),
  ];

  static const List<BoxShadow> nav = [
    BoxShadow(color: Color(0x1F0A1F44), blurRadius: 28, offset: Offset(0, 10)),
  ];
}

/// Rounded-square icon with a coloured gradient.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.color = AppColors.blue, this.size = 44});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppGradients.tile(color),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.5),
    );
  }
}

/// Small drawing of a resume page (name bar, a few text lines, a section bar).
class PaperThumb extends StatelessWidget {
  const PaperThumb({super.key, this.width = 52, this.accent = AppColors.navy, this.shadow = true});

  final double width;
  final Color accent;
  final bool shadow;

  Widget _line(double w, double h, Color c) => Container(
        width: w,
        height: h,
        margin: EdgeInsets.only(bottom: h * 0.9),
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(h)),
      );

  @override
  Widget build(BuildContext context) {
    final u = width / 52; // everything scales from the base width
    return Container(
      width: width,
      height: width * 1.35,
      padding: EdgeInsets.all(6 * u),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7 * u),
        border: Border.all(color: AppColors.border),
        boxShadow: shadow ? AppShadows.soft : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _line(24 * u, 4 * u, accent),
          _line(34 * u, 2.5 * u, AppColors.border),
          SizedBox(height: 3 * u),
          _line(14 * u, 2.5 * u, AppColors.blue),
          _line(38 * u, 2.5 * u, AppColors.border),
          _line(32 * u, 2.5 * u, AppColors.border),
          _line(36 * u, 2.5 * u, AppColors.border),
        ],
      ),
    );
  }
}

/// Layered stack of tilted pages, used as the Home hero illustration.
class PaperStack extends StatelessWidget {
  const PaperStack({super.key, this.size = 120});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.3,
      height: size * 1.5,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: -0.22,
            child: Opacity(opacity: 0.35, child: PaperThumb(width: size, shadow: false)),
          ),
          Transform.rotate(
            angle: 0.12,
            child: Opacity(opacity: 0.6, child: PaperThumb(width: size, shadow: false)),
          ),
          Transform.rotate(angle: -0.03, child: PaperThumb(width: size)),
        ],
      ),
    );
  }
}

/// Small rounded label, e.g. a score or a status.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.background = AppColors.ice,
    this.foreground = AppColors.navy,
    this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: foreground), const SizedBox(width: 4)],
          Text(label, style: TextStyle(color: foreground, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Rounded white surface with a hairline border. The default container for list rows and tiles.
class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.radius = AppSpacing.radiusCard,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}
