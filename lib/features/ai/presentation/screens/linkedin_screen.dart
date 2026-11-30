import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../documents/domain/saved_document.dart';
import '../../../documents/presentation/document_providers.dart';
import '../../../profile/presentation/profile_providers.dart';
import '../../../resume/domain/resume.dart';
import '../../domain/ai_models.dart';
import '../ai_providers.dart';
import '../ai_run_mixin.dart';
import '../ai_tool_page.dart';
import '../ai_widgets.dart';
import '../resume_selector.dart';

const _tones = ['Professional', 'Friendly', 'Confident', 'Storytelling'];

class LinkedInScreen extends ConsumerStatefulWidget {
  const LinkedInScreen({super.key, this.resumeId});

  final String? resumeId;

  @override
  ConsumerState<LinkedInScreen> createState() => _LinkedInScreenState();
}

class _LinkedInScreenState extends ConsumerState<LinkedInScreen>
    with AiRunMixin<LinkedInScreen, LinkedInResult> {
  late final TextEditingController _role =
      TextEditingController(text: ref.read(profileProvider).valueOrNull?.targetRole ?? '');
  final _headline = TextEditingController();
  final _about = TextEditingController();
  String _tone = _tones.first;
  Resume? _resume;
  bool _saving = false;

  @override
  void dispose() {
    _role.dispose();
    _headline.dispose();
    _about.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final r = _resume;
    if (r == null || r.content.isBlank) {
      showSnack(context, 'Choose a resume with some content first.', error: true);
      return;
    }
    final ok = await run(() => ref.read(aiRepositoryProvider).generateLinkedIn(
          resumeText: r.content.toPlainText(),
          targetRole: _role.text.trim(),
          tone: _tone,
        ));
    if (ok && !isDemo) {
      setState(() {
        _headline.text = response!.data.headline;
        _about.text = response!.data.about;
      });
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(documentRepositoryProvider).saveDocument(
            ref.read(uidProvider),
            type: DocumentType.linkedin,
            title: 'LinkedIn - ${_resume?.title ?? 'Resume'}',
            body: '${_headline.text.trim()}\n\n${_about.text.trim()}',
          );
      if (mounted) showSnack(context, 'Saved to Saved documents');
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<Widget> _results(LinkedInResult l) {
    return [
      GenerationWarnings(placeholders: l.placeholders, unverifiedNumbers: l.unverifiedNumbers),
      SectionCard(
        title: 'Headline (editable)',
        trailing: IconButton(
          tooltip: 'Copy headline',
          icon: const Icon(Icons.copy),
          onPressed: () => copyText(context, _headline.text),
        ),
        child: AppTextField(controller: _headline, label: 'Headline', maxLines: 3, minLines: 2, maxLength: 220),
      ),
      SectionCard(
        title: 'About (editable)',
        trailing: IconButton(
          tooltip: 'Copy About text',
          icon: const Icon(Icons.copy),
          onPressed: () => copyText(context, _about.text),
        ),
        child: AppTextField(controller: _about, label: 'About', maxLines: 16, minLines: 8, maxLength: 2600),
      ),
      AppButton(
        label: 'Save both',
        icon: Icons.bookmark_add_outlined,
        loading: _saving,
        onPressed: _save,
      ),
      AppSpacing.gapSm,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AiToolPage(
      title: 'LinkedIn Summary',
      intro: 'Generates a headline and About section from your resume facts only. '
          'Edit freely, then copy it into LinkedIn.',
      inputs: [
        ResumeSelector(initialResumeId: widget.resumeId, onChanged: (r) => _resume = r),
        AppTextField(controller: _role, label: 'Target role (optional)', maxLength: 120),
        DropdownButtonFormField<String>(
          initialValue: _tone,
          decoration: const InputDecoration(labelText: 'Tone'),
          items: [for (final t in _tones) DropdownMenuItem(value: t, child: Text(t))],
          onChanged: (v) => setState(() => _tone = v ?? _tone),
        ),
      ],
      actionLabel: 'Generate LinkedIn text',
      actionIcon: Icons.work_outline,
      onRun: _generate,
      loading: loading,
      errorMessage: errorMessage,
      isDemo: isDemo,
      results: (response == null || isDemo) ? const [] : _results(response!.data),
    );
  }
}
