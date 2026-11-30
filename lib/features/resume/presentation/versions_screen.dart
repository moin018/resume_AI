import 'dart:async';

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
import '../../auth/presentation/auth_providers.dart';
import '../domain/resume.dart';
import 'resume_providers.dart';

class VersionsScreen extends ConsumerWidget {
  const VersionsScreen({super.key, required this.resumeId});

  final String resumeId;

  Future<void> _restore(BuildContext context, WidgetRef ref, ResumeVersion v) async {
    final ok = await confirmDialog(
      context,
      title: 'Restore version ${v.number}?',
      message: 'This creates a new version with the content of version ${v.number}. '
          'Nothing is deleted, so you can always go back.',
      confirmLabel: 'Restore',
    );
    if (!ok) return;
    try {
      await ref.read(resumeRepositoryProvider).restoreVersion(ref.read(uidProvider), resumeId, v);
      if (context.mounted) showSnack(context, 'Version ${v.number} restored');
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  void _view(BuildContext context, ResumeVersion v) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            Text('Version ${v.number}', style: Theme.of(ctx).textTheme.titleLarge),
            Text('${v.source.label} · ${formatDateTime(v.createdAt)}',
                style: Theme.of(ctx).textTheme.bodySmall),
            AppSpacing.gapLg,
            SelectableText(
              v.content.isBlank ? '(empty)' : v.content.toPlainText(),
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCompare(BuildContext context, List<ResumeVersion> versions) async {
    var from = versions[1]; // second newest
    var to = versions[0]; // newest
    final result = await showDialog<(ResumeVersion, ResumeVersion)>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Compare versions'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<ResumeVersion>(
                initialValue: from,
                decoration: const InputDecoration(labelText: 'From (older)'),
                items: [
                  for (final v in versions)
                    DropdownMenuItem(value: v, child: Text('Version ${v.number}')),
                ],
                onChanged: (v) => setState(() => from = v ?? from),
              ),
              AppSpacing.gapLg,
              DropdownButtonFormField<ResumeVersion>(
                initialValue: to,
                decoration: const InputDecoration(labelText: 'To (newer)'),
                items: [
                  for (final v in versions)
                    DropdownMenuItem(value: v, child: Text('Version ${v.number}')),
                ],
                onChanged: (v) => setState(() => to = v ?? to),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            TextButton(
              onPressed: from.id == to.id
                  ? null
                  : () => Navigator.of(ctx).pop((from, to)),
              child: const Text('Compare'),
            ),
          ],
        ),
      ),
    );
    if (result != null && context.mounted) {
      unawaited(context.push(Routes.resumeCompare(resumeId, a: result.$1.id, b: result.$2.id)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versionsAsync = ref.watch(versionsProvider(resumeId));
    final resume = ref.watch(resumeProvider(resumeId)).valueOrNull;
    final versions = versionsAsync.valueOrNull ?? const <ResumeVersion>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Version history'),
        actions: [
          IconButton(
            tooltip: versions.length < 2 ? 'Need at least 2 versions' : 'Compare versions',
            icon: const Icon(Icons.compare),
            onPressed: versions.length < 2 ? null : () => _pickCompare(context, versions),
          ),
        ],
      ),
      body: AsyncValueView<List<ResumeVersion>>(
        value: versionsAsync,
        onRetry: () => ref.invalidate(versionsProvider(resumeId)),
        builder: (list) {
          if (list.isEmpty) {
            return const EmptyView(
              icon: Icons.history,
              title: 'No versions yet',
              message: 'Versions appear here every time you save changes.',
            );
          }
          return ListView(
            children: [
              ResponsiveBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const NoticeBanner(
                      message: 'Every save creates a version. Restoring never deletes anything.',
                    ),
                    AppSpacing.gapLg,
                    if (list.length >= 2)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        child: AppButton(
                          label: 'Compare versions',
                          icon: Icons.compare,
                          secondary: true,
                          onPressed: () => _pickCompare(context, list),
                        ),
                      ),
                    for (final v in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _VersionTile(
                          version: v,
                          isCurrent: v.number == (resume?.versionCount ?? list.first.number),
                          onView: () => _view(context, v),
                          onRestore: () => _restore(context, ref, v),
                          onCompareWithCurrent: () {
                            context.push(Routes.resumeCompare(resumeId, a: v.id, b: list.first.id));
                          },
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

class _VersionTile extends StatelessWidget {
  const _VersionTile({
    required this.version,
    required this.isCurrent,
    required this.onView,
    required this.onRestore,
    required this.onCompareWithCurrent,
  });

  final ResumeVersion version;
  final bool isCurrent;
  final VoidCallback onView;
  final VoidCallback onRestore;
  final VoidCallback onCompareWithCurrent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        onTap: onView,
        leading: CircleAvatar(
          backgroundColor: isCurrent ? AppColors.navy : AppColors.blueSoft,
          child: Text('${version.number}',
              style: TextStyle(color: isCurrent ? Colors.white : AppColors.navy)),
        ),
        title: Row(
          children: [
            Flexible(child: Text(version.source.label)),
            if (isCurrent) ...[
              const SizedBox(width: AppSpacing.sm),
              const Chip(label: Text('Current'), visualDensity: VisualDensity.compact),
            ],
          ],
        ),
        subtitle: Text(
          '${formatDateTime(version.createdAt)}'
          '${version.note.isEmpty ? '' : '\n${version.note}'}',
          style: theme.textTheme.bodySmall,
        ),
        isThreeLine: version.note.isNotEmpty,
        trailing: PopupMenuButton<String>(
          tooltip: 'Version options',
          onSelected: (v) {
            switch (v) {
              case 'view':
                onView();
              case 'compare':
                onCompareWithCurrent();
              case 'restore':
                onRestore();
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'view', child: Text('View')),
            if (!isCurrent) ...const [
              PopupMenuItem(value: 'compare', child: Text('Compare with current')),
              PopupMenuItem(value: 'restore', child: Text('Restore this version')),
            ],
          ],
        ),
      ),
    );
  }
}
