import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/visuals.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/resume.dart';
import '../domain/resume_template.dart';
import 'resume_providers.dart';

class ResumeDetailScreen extends ConsumerWidget {
  const ResumeDetailScreen({super.key, required this.resumeId});

  final String resumeId;

  Future<void> _rename(BuildContext context, WidgetRef ref, Resume r) async {
    final title = await promptDialog(context, title: 'Rename resume', initial: r.title);
    if (title == null || title.isEmpty) return;
    try {
      await ref.read(resumeRepositoryProvider).updateMeta(ref.read(uidProvider), r.id, title: title);
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Resume r) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete "${r.title}"?',
      message: 'The resume and all its versions will be permanently deleted.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(resumeRepositoryProvider).deleteResume(ref.read(uidProvider), r.id);
      if (context.mounted) {
        showSnack(context, 'Resume deleted');
        context.go(Routes.resumes);
      }
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(resumeProvider(resumeId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resume'),
        actions: [
          async.maybeWhen(
            data: (r) => r == null
                ? const SizedBox.shrink()
                : PopupMenuButton<String>(
                    tooltip: 'More options',
                    onSelected: (v) {
                      switch (v) {
                        case 'rename':
                          _rename(context, ref, r);
                        case 'template':
                          context.push('${Routes.templates}?resume=${r.id}');
                        case 'delete':
                          _delete(context, ref, r);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'rename', child: Text('Rename')),
                      PopupMenuItem(value: 'template', child: Text('Change template')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: AsyncValueView<Resume?>(
        value: async,
        onRetry: () => ref.invalidate(resumeProvider(resumeId)),
        builder: (r) {
          if (r == null) {
            return EmptyView(
              icon: Icons.search_off,
              title: 'Resume not found',
              message: 'It may have been deleted.',
              actionLabel: 'Back to My Resumes',
              onAction: () => context.go(Routes.resumes),
            );
          }
          return ListView(
            children: [
              ResponsiveBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(resume: r),
                    AppSpacing.gapLg,
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Edit',
                            icon: Icons.edit_outlined,
                            onPressed: () => context.push(Routes.resumeEdit(r.id)),
                          ),
                        ),
                        AppSpacing.gapMd,
                        Expanded(
                          child: AppButton(
                            label: 'Export PDF',
                            icon: Icons.picture_as_pdf_outlined,
                            secondary: true,
                            onPressed: () => context.push(Routes.resumeExport(r.id)),
                          ),
                        ),
                      ],
                    ),
                    AppSpacing.gapMd,
                    AppButton(
                      label: 'History & version comparison (${r.versionCount})',
                      icon: Icons.history,
                      secondary: true,
                      onPressed: () => context.push(Routes.resumeVersions(r.id)),
                    ),
                    AppSpacing.gapLg,
                    SectionCard(
                      title: 'AI tools for this resume',
                      child: Column(
                        children: [
                          _ToolTile(Icons.analytics_outlined, 'Analyze resume', Routes.analyzer, r.id),
                          _ToolTile(Icons.auto_fix_high_outlined, 'Improve wording', Routes.improver, r.id),
                          _ToolTile(Icons.compare_arrows, 'Match to a job', Routes.matcher, r.id),
                          _ToolTile(Icons.mail_outline, 'Cover letter', Routes.coverLetter, r.id),
                          _ToolTile(Icons.work_outline, 'LinkedIn summary', Routes.linkedin, r.id),
                          _ToolTile(Icons.psychology_outlined, 'Skills recommendations', Routes.skills, r.id),
                          _ToolTile(Icons.route_outlined, 'Career paths', Routes.careers, r.id),
                        ],
                      ),
                    ),
                    AppSpacing.gapLg,
                    SectionCard(
                      title: 'Preview (text)',
                      child: r.content.isBlank
                          ? const NoticeBanner(
                              message: 'This resume is empty. Tap Edit to add your details.')
                          : SelectableText(
                              r.content.toPlainText(),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.resume});

  final Resume resume;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(resume.title, style: theme.textTheme.titleLarge),
                AppSpacing.gapSm,
                Text(
                  'Template: ${ResumeTemplate.byId(resume.templateId).name}\n'
                  'Version ${resume.versionCount} · edited ${formatDateTime(resume.updatedAt)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (resume.lastScore != null)
            Column(
              children: [
                ScoreRing(score: resume.lastScore!, size: 72),
                const SizedBox(height: 4),
                Text('AI estimate', style: theme.textTheme.bodySmall),
                if (resume.scoreIsStale)
                  Text('outdated', style: theme.textTheme.bodySmall?.copyWith(color: AppColors.warning)),
              ],
            ),
        ],
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile(this.icon, this.label, this.route, this.resumeId);

  final IconData icon;
  final String label;
  final String route;
  final String resumeId;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: IconTile(icon: icon, color: AppColors.blue, size: 38),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(Routes.withResume(route, resumeId)),
    );
  }
}
