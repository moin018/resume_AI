import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/visuals.dart';

class _Tool {
  const _Tool(this.icon, this.color, this.title, this.subtitle, this.route);

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String route;
}

const _aiTools = [
  _Tool(Icons.analytics_rounded, AppColors.blue, 'Analyzer', 'Score, strengths and ATS issues', Routes.analyzer),
  _Tool(Icons.auto_fix_high_rounded, AppColors.violet, 'Improver', 'Stronger wording from your facts', Routes.improver),
  _Tool(Icons.compare_arrows_rounded, AppColors.teal, 'Job matcher', 'Compare to a job posting', Routes.matcher),
  _Tool(Icons.mail_rounded, AppColors.amber, 'Cover letter', 'Tailored, nothing invented', Routes.coverLetter),
  _Tool(Icons.work_rounded, AppColors.linkedin, 'LinkedIn', 'Headline and About section', Routes.linkedin),
  _Tool(Icons.psychology_rounded, AppColors.rose, 'Skills', 'What to show and what to learn', Routes.skills),
  _Tool(Icons.route_rounded, AppColors.indigo, 'Career paths', 'Roles that fit, with gaps', Routes.careers),
  _Tool(Icons.chat_bubble_rounded, AppColors.navy, 'Assistant', 'Chat about your career', Routes.chat),
];

const _utilities = [
  _Tool(Icons.dashboard_customize_rounded, AppColors.blue, 'Resume templates', 'Classic, Modern and Compact', Routes.templates),
  _Tool(Icons.upload_file_rounded, AppColors.violet, 'Import from PDF', 'Bring in an existing resume', Routes.resumeImport),
  _Tool(Icons.folder_open_rounded, AppColors.teal, 'Saved documents', 'Letters and LinkedIn texts', Routes.documents),
];

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          children: [
            ResponsiveBody(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('AI tools', style: theme.textTheme.headlineMedium),
                  AppSpacing.gapSm,
                  Text(
                    'Every tool works only from what is in your resume.',
                    style: theme.textTheme.bodySmall,
                  ),
                  AppSpacing.gapXl,
                  // Two tiles per row; IntrinsicHeight keeps both tiles in a row equally tall.
                  for (var i = 0; i < _aiTools.length; i += 2) ...[
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _ToolTile(tool: _aiTools[i])),
                          AppSpacing.gapMd,
                          Expanded(
                            child: i + 1 < _aiTools.length
                                ? _ToolTile(tool: _aiTools[i + 1])
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.gapMd,
                  ],
                  AppSpacing.gapMd,
                  Text('Resume utilities', style: theme.textTheme.titleLarge),
                  AppSpacing.gapMd,
                  for (final t in _utilities) ...[
                    _UtilityRow(tool: t),
                    AppSpacing.gapSm,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({required this.tool});

  final _Tool tool;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Surface(
      onTap: () => context.push(tool.route),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon: tool.icon, color: tool.color, size: 46),
          const SizedBox(height: AppSpacing.lg),
          Text(tool.title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(tool.subtitle, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _UtilityRow extends StatelessWidget {
  const _UtilityRow({required this.tool});

  final _Tool tool;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Surface(
      onTap: () => context.push(tool.route),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md + 2),
      child: Row(
        children: [
          IconTile(icon: tool.icon, color: tool.color, size: 40),
          const SizedBox(width: AppSpacing.md + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tool.title, style: theme.textTheme.titleMedium),
                Text(tool.subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
