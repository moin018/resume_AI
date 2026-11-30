import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../resume/domain/resume.dart';
import '../../domain/ai_models.dart';
import '../ai_providers.dart';
import '../ai_run_mixin.dart';
import '../ai_tool_page.dart';
import '../resume_selector.dart';

class MatcherScreen extends ConsumerStatefulWidget {
  const MatcherScreen({super.key, this.resumeId});

  final String? resumeId;

  @override
  ConsumerState<MatcherScreen> createState() => _MatcherScreenState();
}

class _MatcherScreenState extends ConsumerState<MatcherScreen>
    with AiRunMixin<MatcherScreen, MatchResult> {
  final _formKey = GlobalKey<FormState>();
  final _job = TextEditingController();
  Resume? _resume;

  @override
  void dispose() {
    _job.dispose();
    super.dispose();
  }

  Future<void> _match() async {
    if (!_formKey.currentState!.validate()) return;
    final r = _resume;
    if (r == null || r.content.isBlank) {
      showSnack(context, 'Choose a resume with some content first.', error: true);
      return;
    }
    await run(() => ref.read(aiRepositoryProvider).matchJob(
          resumeText: r.content.toPlainText(),
          jobDescription: _job.text.trim(),
        ));
  }

  List<Widget> _results(MatchResult m) {
    final theme = Theme.of(context);
    return [
      SectionCard(
        child: Row(
          children: [
            ScoreRing(score: m.matchScore),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Match estimate', style: theme.textTheme.titleMedium),
                  AppSpacing.gapSm,
                  Text(m.summary),
                ],
              ),
            ),
          ],
        ),
      ),
      SectionCard(
        title: 'Found in your resume',
        child: ChipWrap(
          labels: m.matchedKeywords,
          background: AppColors.successSoft,
          foreground: AppColors.success,
        ),
      ),
      SectionCard(
        title: 'Asked for in the job, not in your resume',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ChipWrap(
              labels: m.missingKeywords,
              background: AppColors.warningSoft,
              foreground: AppColors.warning,
            ),
            AppSpacing.gapMd,
            Text(
              'Only add a keyword to your resume if you genuinely have that skill or experience.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
      SectionCard(title: 'Recommendations', child: BulletList(items: m.recommendations)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: AiToolPage(
        title: 'Job Matcher',
        intro: 'Paste a job description to see which requirements your resume already covers '
            'and which it does not. Keywords are checked against your actual resume text.',
        inputs: [
          ResumeSelector(initialResumeId: widget.resumeId, onChanged: (r) => _resume = r),
          AppTextField(
            controller: _job,
            label: 'Job description',
            hint: 'Paste the full job posting here',
            maxLines: 12,
            minLines: 8,
            maxLength: 8000,
            validator: Validators.minLength(40, label: 'Job description'),
          ),
        ],
        actionLabel: 'Match my resume',
        actionIcon: Icons.compare_arrows,
        onRun: _match,
        loading: loading,
        errorMessage: errorMessage,
        isDemo: isDemo,
        results: (response == null || isDemo) ? const [] : _results(response!.data),
      ),
    );
  }
}
