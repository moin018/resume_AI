import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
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
import '../resume_selector.dart';

class AnalyzerScreen extends ConsumerStatefulWidget {
  const AnalyzerScreen({super.key, this.resumeId});

  final String? resumeId;

  @override
  ConsumerState<AnalyzerScreen> createState() => _AnalyzerScreenState();
}

class _AnalyzerScreenState extends ConsumerState<AnalyzerScreen>
    with AiRunMixin<AnalyzerScreen, AnalysisResult> {
  late final TextEditingController _role =
      TextEditingController(text: ref.read(profileProvider).valueOrNull?.targetRole ?? '');
  Resume? _resume;

  @override
  void dispose() {
    _role.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final r = _resume;
    if (r == null) {
      showSnack(context, 'Choose a resume first.', error: true);
      return;
    }
    if (r.content.isBlank) {
      showSnack(context, 'This resume is empty. Add content first.', error: true);
      return;
    }
    final ok = await run(() => ref.read(aiRepositoryProvider).analyzeResume(
          resumeText: r.content.toPlainText(),
          targetRole: _role.text.trim(),
        ));
    // Only real results update the saved score; demo output is never stored.
    if (ok && !isDemo && mounted) {
      try {
        await ref.read(resumeRepositoryProvider).saveAnalysisScore(
              ref.read(uidProvider),
              r.id,
              score: response!.data.score,
              versionNumber: r.versionCount,
            );
      } catch (_) {
        // The analysis is still shown; saving the score is a convenience.
      }
    }
  }

  List<Widget> _results(AnalysisResult a) {
    final theme = Theme.of(context);
    return [
      SectionCard(
        child: Row(
          children: [
            ScoreRing(score: a.score),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AI score estimate', style: theme.textTheme.titleMedium),
                  Text('A rough guide only, not a hiring prediction.', style: theme.textTheme.bodySmall),
                  AppSpacing.gapSm,
                  Text(a.summary, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
      if (a.sections.isNotEmpty)
        SectionCard(
          title: 'Section scores',
          child: Column(
            children: [
              for (final s in a.sections)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(s.name, style: theme.textTheme.titleMedium)),
                          Text('${s.score}'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: s.score.clamp(0, 100) / 100,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                        backgroundColor: AppColors.border,
                      ),
                      const SizedBox(height: 4),
                      Text(s.feedback, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
            ],
          ),
        ),
      SectionCard(
        title: 'Strengths',
        child: BulletList(items: a.strengths, icon: Icons.check_circle, color: AppColors.success),
      ),
      SectionCard(
        title: 'Weaknesses',
        child: BulletList(items: a.weaknesses, icon: Icons.error_outline, color: AppColors.warning),
      ),
      if (a.atsIssues.isNotEmpty)
        SectionCard(title: 'ATS (applicant tracking) issues', child: BulletList(items: a.atsIssues)),
      SectionCard(title: 'Suggestions', child: BulletList(items: a.suggestions)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AiToolPage(
      title: 'Resume Analyzer',
      intro: 'Get an AI review of your resume: strengths, weaknesses, ATS issues and next steps. '
          'Nothing is changed in your resume.',
      inputs: [
        ResumeSelector(initialResumeId: widget.resumeId, onChanged: (r) => _resume = r),
        AppTextField(
          controller: _role,
          label: 'Target role (optional)',
          hint: 'e.g. Junior Flutter Developer',
          maxLength: 120,
        ),
      ],
      actionLabel: 'Analyze my resume',
      actionIcon: Icons.analytics_outlined,
      onRun: _analyze,
      loading: loading,
      errorMessage: errorMessage,
      isDemo: isDemo,
      results: (response == null || isDemo) ? const [] : _results(response!.data),
    );
  }
}
