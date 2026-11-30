import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dialogs.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/resume.dart';
import '../domain/resume_template.dart';
import 'resume_providers.dart';

/// Browse the three templates. With `?resume=<id>` the choice is applied to that resume;
/// otherwise the user picks a resume first.
class TemplatesScreen extends ConsumerWidget {
  const TemplatesScreen({super.key, this.resumeId});

  final String? resumeId;

  Future<void> _apply(BuildContext context, WidgetRef ref, ResumeTemplate t) async {
    var targetId = resumeId;

    if (targetId == null) {
      final resumes = ref.read(resumesProvider).valueOrNull ?? const <Resume>[];
      if (resumes.isEmpty) {
        showSnack(context, 'Create a resume first, then pick a template.', error: true);
        return;
      }
      final chosen = await showModalBottomSheet<Resume>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text('Apply to which resume?', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
              for (final r in resumes)
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(r.title),
                  onTap: () => Navigator.of(ctx).pop(r),
                ),
            ],
          ),
        ),
      );
      if (chosen == null) return;
      targetId = chosen.id;
    }

    try {
      await ref.read(resumeRepositoryProvider).updateMeta(ref.read(uidProvider), targetId, templateId: t.id);
      if (!context.mounted) return;
      showSnack(context, '${t.name} template applied');
      if (resumeId != null) {
        context.pop();
      } else {
        unawaited(context.push(Routes.resumeExport(targetId)));
      }
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = resumeId == null
        ? null
        : ref.watch(resumeProvider(resumeId!)).valueOrNull?.templateId;

    return Scaffold(
      appBar: AppBar(title: const Text('Resume templates')),
      body: ListView(
        children: [
          ResponsiveBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const NoticeBanner(
                  message: 'All templates are single-column with real text, so applicant '
                      'tracking systems can read them.',
                ),
                AppSpacing.gapLg,
                for (final t in ResumeTemplate.all) ...[
                  SectionCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Thumb(template: t),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(t.name, style: Theme.of(context).textTheme.titleMedium),
                                  if (current == t.id) ...[
                                    const SizedBox(width: AppSpacing.sm),
                                    const Chip(label: Text('In use'), visualDensity: VisualDensity.compact),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(t.description, style: Theme.of(context).textTheme.bodySmall),
                              const SizedBox(height: 4),
                              Text('Best for: ${t.bestFor}', style: Theme.of(context).textTheme.bodySmall),
                              AppSpacing.gapMd,
                              AppButton(
                                label: current == t.id ? 'Selected' : 'Use this template',
                                secondary: current == t.id,
                                onPressed: () => _apply(context, ref, t),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppSpacing.gapLg,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tiny drawing of each layout.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.template});

  final ResumeTemplate template;

  Widget _line(double w, {Color color = AppColors.border, double h = 4}) => Container(
        width: w,
        height: h,
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
      );

  @override
  Widget build(BuildContext context) {
    final modern = template.id == 'modern';
    final compact = template.id == 'compact';
    final classic = template.id == 'classic';
    return Container(
      width: 72,
      height: 100,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: classic ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          if (modern)
            Container(
              height: 18,
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(3)),
            )
          else
            _line(36, color: AppColors.text, h: 5),
          _line(48),
          _line(compact ? 56 : 40, color: modern ? AppColors.blue : AppColors.textMuted),
          _line(56),
          _line(50),
          if (compact) ...[_line(56), _line(44), _line(52)],
          _line(30, color: modern ? AppColors.blue : AppColors.textMuted),
          _line(54),
        ],
      ),
    );
  }
}
