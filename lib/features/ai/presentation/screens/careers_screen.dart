import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../resume/domain/resume.dart';
import '../../domain/ai_models.dart';
import '../ai_providers.dart';
import '../ai_run_mixin.dart';
import '../ai_tool_page.dart';
import '../resume_selector.dart';

class CareersScreen extends ConsumerStatefulWidget {
  const CareersScreen({super.key, this.resumeId});

  final String? resumeId;

  @override
  ConsumerState<CareersScreen> createState() => _CareersScreenState();
}

class _CareersScreenState extends ConsumerState<CareersScreen>
    with AiRunMixin<CareersScreen, CareerPathsResult> {
  final _interests = TextEditingController();
  Resume? _resume;

  @override
  void dispose() {
    _interests.dispose();
    super.dispose();
  }

  Future<void> _suggest() async {
    final r = _resume;
    if (r == null || r.content.isBlank) {
      showSnack(context, 'Choose a resume with some content first.', error: true);
      return;
    }
    await run(() => ref.read(aiRepositoryProvider).suggestCareerPaths(
          resumeText: r.content.toPlainText(),
          interests: _interests.text.trim(),
        ));
  }

  List<Widget> _results(CareerPathsResult res) {
    final theme = Theme.of(context);
    if (res.paths.isEmpty) {
      return const [NoticeBanner(message: 'No career paths were suggested. Try adding more detail to your resume.')];
    }
    return [
      for (final p in res.paths)
        SectionCard(
          title: p.title,
          trailing: Text('Fit ${p.fit}%', style: theme.textTheme.labelLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.whyFits),
              if (p.gaps.isNotEmpty) ...[
                AppSpacing.gapMd,
                Text('Gaps to close', style: theme.textTheme.titleMedium),
                AppSpacing.gapSm,
                BulletList(items: p.gaps),
              ],
              if (p.nextSteps.isNotEmpty) ...[
                AppSpacing.gapMd,
                Text('Next steps', style: theme.textTheme.titleMedium),
                AppSpacing.gapSm,
                BulletList(items: p.nextSteps, icon: Icons.arrow_forward),
              ],
            ],
          ),
        ),
      Text(
        'Fit percentages are rough AI estimates based only on what your resume says.',
        style: theme.textTheme.bodySmall,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AiToolPage(
      title: 'Career Paths',
      intro: 'Explore roles that fit your background, with honest gaps and practical next steps.',
      inputs: [
        ResumeSelector(initialResumeId: widget.resumeId, onChanged: (r) => _resume = r),
        AppTextField(
          controller: _interests,
          label: 'Interests or goals (optional)',
          hint: 'e.g. I enjoy mobile apps and want to move into leadership',
          maxLines: 3,
          minLines: 2,
          maxLength: 500,
        ),
      ],
      actionLabel: 'Suggest career paths',
      actionIcon: Icons.route_outlined,
      onRun: _suggest,
      loading: loading,
      errorMessage: errorMessage,
      isDemo: isDemo,
      results: (response == null || isDemo) ? const [] : _results(response!.data),
    );
  }
}
