import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/visuals.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/resume.dart';
import '../domain/resume_template.dart';
import 'resume_providers.dart';

class ResumeListScreen extends ConsumerWidget {
  const ResumeListScreen({super.key});

  Future<void> _duplicate(BuildContext context, WidgetRef ref, Resume r) async {
    try {
      final id = await ref.read(resumeRepositoryProvider).duplicateResume(ref.read(uidProvider), r);
      if (context.mounted) {
        showSnack(context, 'Resume duplicated');
        unawaited(context.push(Routes.resumeDetail(id)));
      }
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Resume r) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete "${r.title}"?',
      message: 'The resume and all ${r.versionCount} version(s) will be permanently deleted.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(resumeRepositoryProvider).deleteResume(ref.read(uidProvider), r.id);
      if (context.mounted) showSnack(context, 'Resume deleted');
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resumes = ref.watch(resumesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Text('My resumes', style: theme.textTheme.headlineSmall),
        actions: [
          IconButton(
            tooltip: 'Import from PDF',
            icon: const Icon(Icons.upload_file_rounded),
            onPressed: () => context.push(Routes.resumeImport),
          ),
          IconButton(
            tooltip: 'Templates',
            icon: const Icon(Icons.dashboard_customize_rounded),
            onPressed: () => context.push(Routes.templates),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.resumeNew),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New resume'),
      ),
      body: AsyncValueView<List<Resume>>(
        value: resumes,
        onRetry: () => ref.invalidate(resumesProvider),
        builder: (list) {
          if (list.isEmpty) {
            return EmptyView(
              icon: Icons.description_rounded,
              title: 'No resumes yet',
              message: 'Build one from scratch, or import an existing PDF to improve it with AI.',
              actionLabel: 'Create your first resume',
              onAction: () => context.push(Routes.resumeNew),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 96),
            itemCount: list.length,
            separatorBuilder: (_, __) => AppSpacing.gapMd,
            itemBuilder: (context, i) {
              final r = list[i];
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
                  child: _ResumeCard(
                    resume: r,
                    onOpen: () => context.push(Routes.resumeDetail(r.id)),
                    onDuplicate: () => _duplicate(context, ref, r),
                    onDelete: () => _delete(context, ref, r),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({
    required this.resume,
    required this.onOpen,
    required this.onDuplicate,
    required this.onDelete,
  });

  final Resume resume;
  final VoidCallback onOpen;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final score = resume.lastScore;
    return Surface(
      onTap: onOpen,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 88,
            decoration: BoxDecoration(
              color: AppColors.ice,
              borderRadius: BorderRadius.circular(AppSpacing.radius),
            ),
            alignment: Alignment.center,
            child: const PaperThumb(width: 40, shadow: false),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(resume.title,
                    style: theme.textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text(
                  '${ResumeTemplate.byId(resume.templateId).name} template',
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  'Version ${resume.versionCount}  •  ${formatDate(resume.updatedAt)}',
                  style: theme.textTheme.bodySmall,
                ),
                if (score != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Pill(
                    icon: Icons.auto_awesome,
                    label: resume.scoreIsStale ? 'Score $score (outdated)' : 'Score $score',
                    background: resume.scoreIsStale ? AppColors.warningSoft : AppColors.blueSoft,
                    foreground: resume.scoreIsStale ? AppColors.warning : AppColors.blue,
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'More options',
            onSelected: (v) => v == 'copy' ? onDuplicate() : onDelete(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'copy', child: Text('Duplicate')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}
