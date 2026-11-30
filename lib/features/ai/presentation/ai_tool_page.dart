import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/common_widgets.dart';

/// Common layout for every AI tool: intro, inputs, run button, error, demo banner, results.
class AiToolPage extends StatelessWidget {
  const AiToolPage({
    super.key,
    required this.title,
    required this.intro,
    required this.inputs,
    required this.actionLabel,
    required this.onRun,
    required this.loading,
    this.errorMessage,
    this.isDemo = false,
    this.results = const [],
    this.actionIcon = Icons.auto_awesome,
  });

  final String title;
  final String intro;
  final List<Widget> inputs;
  final String actionLabel;
  final IconData actionIcon;
  final VoidCallback? onRun;
  final bool loading;
  final String? errorMessage;
  final bool isDemo;
  final List<Widget> results;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          ResponsiveBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NoticeBanner(message: intro),
                AppSpacing.gapLg,
                for (final w in inputs) ...[w, AppSpacing.gapMd],
                AppSpacing.gapSm,
                AppButton(label: actionLabel, icon: actionIcon, loading: loading, onPressed: onRun),
                if (loading) ...[
                  AppSpacing.gapMd,
                  Text(
                    'This can take up to a minute…',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (errorMessage != null) ...[
                  AppSpacing.gapLg,
                  NoticeBanner(
                    icon: Icons.error_outline,
                    message: errorMessage!,
                    background: const Color(0xFFFEE2E2),
                    foreground: const Color(0xFFB91C1C),
                  ),
                ],
                if (isDemo) ...[AppSpacing.gapLg, const DemoBanner()],
                if (results.isNotEmpty) ...[
                  AppSpacing.gapXl,
                  for (final r in results) ...[r, AppSpacing.gapLg],
                  Text(
                    'AI-generated. Review everything for accuracy before you use it.',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
