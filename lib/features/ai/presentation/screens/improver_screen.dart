import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../profile/presentation/profile_providers.dart';
import '../../../resume/domain/resume.dart';
import '../../../resume/presentation/resume_providers.dart';
import '../../domain/ai_models.dart';
import '../ai_providers.dart';
import '../ai_run_mixin.dart';
import '../ai_tool_page.dart';
import '../ai_widgets.dart';
import '../resume_selector.dart';

/// Suggests better wording for existing text. Nothing is applied until the user
/// selects suggestions and confirms; applying creates a new resume version.
class ImproverScreen extends ConsumerStatefulWidget {
  const ImproverScreen({super.key, this.resumeId});

  final String? resumeId;

  @override
  ConsumerState<ImproverScreen> createState() => _ImproverScreenState();
}

class _ImproverScreenState extends ConsumerState<ImproverScreen>
    with AiRunMixin<ImproverScreen, ImproveResult> {
  late final TextEditingController _role =
      TextEditingController(text: ref.read(profileProvider).valueOrNull?.targetRole ?? '');
  final _facts = TextEditingController();
  Resume? _resume;
  final Set<int> _selected = {};
  bool _applying = false;

  @override
  void dispose() {
    _role.dispose();
    _facts.dispose();
    super.dispose();
  }

  Future<void> _improve() async {
    final r = _resume;
    if (r == null || r.content.isBlank) {
      showSnack(context, 'Choose a resume with some content first.', error: true);
      return;
    }
    _selected.clear();
    final ok = await run(() => ref.read(aiRepositoryProvider).improveResume(
          resumeText: r.content.toPlainText(),
          targetRole: _role.text.trim(),
          extraFacts: _facts.text.trim(),
        ));
    if (ok && !isDemo && mounted) {
      final items = response!.data.improvements;
      setState(() {
        // Suggestions that contain unverified numbers start unchecked.
        for (var i = 0; i < items.length; i++) {
          if (!items[i].needsVerification) _selected.add(i);
        }
      });
    }
  }

  Future<void> _apply() async {
    final r = _resume;
    final items = response?.data.improvements ?? const <Improvement>[];
    if (r == null || _selected.isEmpty) return;

    var content = r.content;
    var applied = 0;
    for (final i in (_selected.toList()..sort())) {
      final next = content.replaceText(items[i].original, items[i].improved);
      if (next != null) {
        content = next;
        applied++;
      }
    }
    if (applied == 0) {
      showSnack(context,
          'Could not apply: the original text was not found (the resume may have changed). '
          'Use Copy and paste it manually.',
          error: true);
      return;
    }

    final ok = await confirmDialog(
      context,
      title: 'Apply $applied suggestion(s)?',
      message: 'A new version is created, so you can compare or restore the previous one any time.',
      confirmLabel: 'Apply',
    );
    if (!ok || !mounted) return;

    setState(() => _applying = true);
    try {
      await ref.read(resumeRepositoryProvider).saveNewVersion(
            ref.read(uidProvider),
            r.id,
            content: content,
            source: VersionSource.aiImprove,
            note: 'AI wording improvements ($applied applied)',
          );
      if (!mounted) return;
      setState(() {
        response = null;
        _selected.clear();
      });
      showSnack(context, 'Applied. Saved as a new version.');
      unawaited(context.push(Routes.resumeVersions(r.id)));
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  List<Widget> _results(ImproveResult res) {
    final theme = Theme.of(context);
    return [
      if (res.summary.isNotEmpty) SectionCard(child: Text(res.summary)),
      if (res.improvements.isEmpty)
        const NoticeBanner(message: 'No safe improvements were found for this resume.'),
      for (var i = 0; i < res.improvements.length; i++)
        _ImprovementCard(
          item: res.improvements[i],
          selected: _selected.contains(i),
          onChanged: (v) => setState(() {
            if (v) {
              _selected.add(i);
            } else {
              _selected.remove(i);
            }
          }),
        ),
      if (res.improvements.isNotEmpty)
        AppButton(
          label: 'Apply ${_selected.length} selected',
          icon: Icons.check,
          loading: _applying,
          onPressed: _selected.isEmpty ? null : _apply,
        ),
      if (res.unverifiedClaims.isNotEmpty)
        SectionCard(
          title: 'The AI was unsure about',
          child: BulletList(items: res.unverifiedClaims, icon: Icons.help_outline, color: AppColors.warning),
        ),
      if (res.notes.isNotEmpty)
        SectionCard(
          title: 'Notes',
          child: Text(res.notes.join('\n'), style: theme.textTheme.bodySmall),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AiToolPage(
      title: 'Resume Improver',
      intro: 'Rewrites weak wording using only facts already in your resume. '
          'Suggestions that add numbers you never wrote are flagged and unchecked by default.',
      inputs: [
        ResumeSelector(initialResumeId: widget.resumeId, onChanged: (r) => _resume = r),
        AppTextField(controller: _role, label: 'Target role (optional)', maxLength: 120),
        AppTextField(
          controller: _facts,
          label: 'Extra true facts (optional)',
          hint: 'e.g. "I led a team of 5". The AI may use these, nothing else.',
          maxLines: 4,
          minLines: 2,
          maxLength: 1000,
        ),
      ],
      actionLabel: 'Suggest improvements',
      actionIcon: Icons.auto_fix_high,
      onRun: _improve,
      loading: loading,
      errorMessage: errorMessage,
      isDemo: isDemo,
      results: (response == null || isDemo) ? const [] : _results(response!.data),
    );
  }
}

class _ImprovementCard extends StatelessWidget {
  const _ImprovementCard({required this.item, required this.selected, required this.onChanged});

  final Improvement item;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Checkbox(value: selected, onChanged: (v) => onChanged(v ?? false)),
                Expanded(child: Text(item.section, style: theme.textTheme.titleMedium)),
                IconButton(
                  tooltip: 'Copy improved text',
                  icon: const Icon(Icons.copy, size: 20),
                  onPressed: () => copyText(context, item.improved),
                ),
              ],
            ),
            if (item.needsVerification)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: NoticeBanner.warning(
                  message: 'Contains numbers not found in your resume: '
                      '${item.unverifiedNumbers.join(', ')}. Keep only if true.',
                ),
              ),
            _labelled('Before', item.original, AppColors.dangerSoft, AppColors.danger, theme),
            AppSpacing.gapSm,
            _labelled('After', item.improved, AppColors.successSoft, AppColors.success, theme),
            if (item.reason.isNotEmpty) ...[
              AppSpacing.gapSm,
              Text('Why: ${item.reason}', style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }

  Widget _labelled(String label, String text, Color bg, Color fg, ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 12)),
          const SizedBox(height: 2),
          SelectableText(text, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
