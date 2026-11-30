import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../documents/domain/saved_document.dart';
import '../../../documents/presentation/document_providers.dart';
import '../../../resume/domain/resume.dart';
import '../../domain/ai_models.dart';
import '../ai_providers.dart';
import '../ai_run_mixin.dart';
import '../ai_tool_page.dart';
import '../ai_widgets.dart';
import '../resume_selector.dart';

const _tones = ['Professional', 'Friendly', 'Confident', 'Concise'];

class CoverLetterScreen extends ConsumerStatefulWidget {
  const CoverLetterScreen({super.key, this.resumeId});

  final String? resumeId;

  @override
  ConsumerState<CoverLetterScreen> createState() => _CoverLetterScreenState();
}

class _CoverLetterScreenState extends ConsumerState<CoverLetterScreen>
    with AiRunMixin<CoverLetterScreen, CoverLetterResult> {
  final _formKey = GlobalKey<FormState>();
  final _job = TextEditingController();
  final _facts = TextEditingController();
  final _letter = TextEditingController();
  String _tone = _tones.first;
  Resume? _resume;
  bool _saving = false;

  @override
  void dispose() {
    _job.dispose();
    _facts.dispose();
    _letter.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (!_formKey.currentState!.validate()) return;
    final r = _resume;
    if (r == null || r.content.isBlank) {
      showSnack(context, 'Choose a resume with some content first.', error: true);
      return;
    }
    final ok = await run(() => ref.read(aiRepositoryProvider).generateCoverLetter(
          resumeText: r.content.toPlainText(),
          jobDescription: _job.text.trim(),
          tone: _tone,
          extraFacts: _facts.text.trim(),
        ));
    if (ok && !isDemo) {
      setState(() => _letter.text = response!.data.body);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(documentRepositoryProvider).saveDocument(
            ref.read(uidProvider),
            type: DocumentType.coverLetter,
            title: 'Cover letter - ${_resume?.title ?? 'Resume'}',
            body: _letter.text,
          );
      if (mounted) showSnack(context, 'Saved to Saved documents');
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<Widget> _results(CoverLetterResult c) {
    return [
      GenerationWarnings(placeholders: c.placeholders, unverifiedNumbers: c.unverifiedNumbers),
      SectionCard(
        title: c.subject.isEmpty ? 'Your cover letter (editable)' : 'Subject: ${c.subject}',
        child: AppTextField(
          controller: _letter,
          label: 'Letter',
          maxLines: 24,
          minLines: 12,
          maxLength: 6000,
        ),
      ),
      Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Copy',
              icon: Icons.copy,
              secondary: true,
              onPressed: () => copyText(context, _letter.text),
            ),
          ),
          AppSpacing.gapMd,
          Expanded(
            child: AppButton(
              label: 'Save',
              icon: Icons.bookmark_add_outlined,
              loading: _saving,
              onPressed: _save,
            ),
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: AiToolPage(
        title: 'Cover Letter',
        intro: 'Creates a tailored letter from your resume and the job description. '
            'It only uses facts from your resume and marks unknown details as [placeholders].',
        inputs: [
          ResumeSelector(initialResumeId: widget.resumeId, onChanged: (r) => _resume = r),
          AppTextField(
            controller: _job,
            label: 'Job description',
            maxLines: 10,
            minLines: 6,
            maxLength: 8000,
            validator: Validators.minLength(40, label: 'Job description'),
          ),
          DropdownButtonFormField<String>(
            initialValue: _tone,
            decoration: const InputDecoration(labelText: 'Tone'),
            items: [for (final t in _tones) DropdownMenuItem(value: t, child: Text(t))],
            onChanged: (v) => setState(() => _tone = v ?? _tone),
          ),
          AppTextField(
            controller: _facts,
            label: 'Extra true details (optional)',
            hint: 'e.g. why you want this company, availability date',
            maxLines: 3,
            minLines: 2,
            maxLength: 1000,
          ),
        ],
        actionLabel: 'Generate cover letter',
        actionIcon: Icons.mail_outline,
        onRun: _generate,
        loading: loading,
        errorMessage: errorMessage,
        isDemo: isDemo,
        results: (response == null || isDemo) ? const [] : _results(response!.data),
      ),
    );
  }
}
