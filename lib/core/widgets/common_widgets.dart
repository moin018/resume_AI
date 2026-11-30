import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Centers content and limits its width on tablets / landscape.
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({super.key, required this.child, this.padding = AppSpacing.screen});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// White rounded surface with a hairline border and an optional title.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, this.trailing, required this.child});

  final String? title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg + 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(child: Text(title!, style: Theme.of(context).textTheme.titleMedium)),
                if (trailing != null) trailing!,
              ],
            ),
            AppSpacing.gapMd,
          ],
          child,
        ],
      ),
    );
  }
}

/// Circular score indicator (0-100). Always labelled as an estimate by callers.
class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.score, this.size = 88});

  final int score;
  final double size;

  Color get _color {
    if (score >= 75) return AppColors.success;
    if (score >= 50) return AppColors.amber;
    return AppColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    final value = score.clamp(0, 100);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: value / 100,
              strokeWidth: size * 0.11,
              strokeCap: StrokeCap.round,
              backgroundColor: AppColors.ice,
              color: _color,
            ),
          ),
          Text(
            '$value',
            style: TextStyle(
              fontSize: size * 0.32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// A small bullet list used by AI results.
class BulletList extends StatelessWidget {
  const BulletList({super.key, required this.items, this.icon = Icons.circle, this.color});

  final List<String> items;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Text('Nothing to show.', style: Theme.of(context).textTheme.bodySmall);
    }
    final isDot = icon == Icons.circle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: isDot ? 7 : 2),
                  child: Icon(icon, size: isDot ? 6 : 18, color: color ?? AppColors.blue),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text(item, style: Theme.of(context).textTheme.bodyMedium)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Wrap of pill labels, e.g. keywords.
class ChipWrap extends StatelessWidget {
  const ChipWrap({super.key, required this.labels, this.background, this.foreground});

  final List<String> labels;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) {
      return Text('None', style: Theme.of(context).textTheme.bodySmall);
    }
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final l in labels)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: background ?? AppColors.ice,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              l,
              style: TextStyle(
                color: foreground ?? AppColors.navy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

/// Inline notice (info / warning / error).
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline,
    this.background = AppColors.ice,
    this.foreground = AppColors.navy,
  });

  final String message;
  final IconData icon;
  final Color background;
  final Color foreground;

  const NoticeBanner.warning({super.key, required this.message})
      : icon = Icons.warning_amber_rounded,
        background = AppColors.warningSoft,
        foreground = AppColors.warning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: foreground),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: foreground, fontSize: 13, height: 1.45, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

/// Permanent banner shown whenever a result came from demo mode (no AI key on the server).
class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return const NoticeBanner.warning(
      message: 'DEMO MODE: the AI backend has no API key, so this is placeholder output. '
          'No real analysis of your content was done.',
    );
  }
}
