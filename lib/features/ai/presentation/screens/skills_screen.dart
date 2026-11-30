import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../profile/presentation/profile_providers.dart';
import '../../../resume/domain/resume.dart';
import '../../domain/ai_models.dart';
import '../ai_providers.dart';
import '../ai_run_mixin.dart';
import '../ai_tool_page.dart';
import '../resume_selector.dart';

class SkillsScreen extends ConsumerStatefulWidget {
  const SkillsScreen({super.key, this.resumeId});

  final String? resumeId;

  @override
  ConsumerState<SkillsScreen> createState() => _SkillsScreenState();
}

class _SkillsScreenState extends ConsumerState<SkillsScreen>
    with AiRunMixin<SkillsScreen, SkillsResult> {
  late final TextEditingController _role =
      TextEditingController(text: ref.read(profileProvider).valueOrNull?.targetRole ?? '');
  Resume? _resume;

  @override
  void dispose() {
    _role.dispose();
    super.dispose();
  }

  Future<void> _recommend() async {
    final r = _resume;
    if (r == null || r.content.isBlank) {
      showSnack(context, 'Choose a resume with some content first.', error: true);
      return;
    }
    await run(() => ref.read(aiRepositoryProvider).recommendSkills(
          resumeText: r.content.toPlainText(),
          targetRole: _role.text.trim(),
        ));
  }

  Color _priorityColor(String p) => switch (p) {
        'high' => AppColors.danger,
        'low' => AppColors.textMuted,
        _ => AppColors.warning,
      };

  List<Widget> _results(SkillsResult s) {
    final theme = Theme.of(context);
    return [
      SectionCard(
        title: 'Skills you already have: highlight these',
        child: s.highlight.isEmpty
            ? Text('No matching skills found in your resume.', style: theme.textTheme.bodySmall)
            : Column(
                children: [
                  for (final h in s.highlight)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.check_circle, color: AppColors.success),
                      title: Text(h.skill),
                      subtitle: h.evidence.isEmpty ? null : Text(h.evidence),
                    ),
                ],
              ),
      ),
      SectionCard(
        title: 'Skills to learn (you do not list these yet)',
        child: s.learn.isEmpty
            ? Text('No gaps found.', style: theme.textTheme.bodySmall)
            : Column(
                children: [
                  for (final l in s.learn)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.school_outlined, color: _priorityColor(l.priority)),
                      title: Text(l.skill),
                      subtitle: l.reason.isEmpty ? null : Text(l.reason),
                      trailing: Text(
                        l.priority.toUpperCase(),
                        style: TextStyle(
                          color: _priorityColor(l.priority),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  AppSpacing.gapSm,
                  Text(
                    'Add a skill to your resume only after you have actually learned it.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AiToolPage(
      title: 'Skills Recommendations',
      intro: 'See which of your skills to emphasize, and which skills to learn next for your target role.',
      inputs: [
        ResumeSelector(initialResumeId: widget.resumeId, onChanged: (r) => _resume = r),
        AppTextField(
          controller: _role,
          label: 'Target role (optional)',
          hint: 'e.g. Mobile Developer',
          maxLength: 120,
        ),
      ],
      actionLabel: 'Recommend skills',
      actionIcon: Icons.psychology_outlined,
      onRun: _recommend,
      loading: loading,
      errorMessage: errorMessage,
      isDemo: isDemo,
      results: (response == null || isDemo) ? const [] : _results(response!.data),
    );
  }
}
