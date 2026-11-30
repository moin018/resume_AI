import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dialogs.dart';
import '../../ai/presentation/ai_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../profile/presentation/consent_dialog.dart';
import '../domain/resume.dart';
import '../domain/resume_content.dart';
import 'resume_providers.dart';

/// Import a resume: read a PDF (or paste text), then either let the AI structure it
/// into sections or store the text as-is. The user always reviews the result in the editor.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  static const int _maxChars = 20000;

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController(text: 'Imported resume');
  final _text = TextEditingController();
  String? _fileName;
  bool _reading = false;
  bool _working = false;

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickPdf() async {
    setState(() => _reading = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return; // user cancelled
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        if (mounted) showSnack(context, 'Could not read that file. Try another one.', error: true);
        return;
      }
      final text = await ref.read(resumeTextExtractorProvider).extractFromPdf(bytes);
      if (!mounted) return;
      setState(() {
        _fileName = file.name;
        _text.text = text.length > _maxChars ? text.substring(0, _maxChars) : text;
        _title.text = file.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
      });
      if (text.length > _maxChars) {
        showSnack(context, 'The PDF is long, so only the first $_maxChars characters were kept.');
      }
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  Future<String> _create(ResumeContent content, {required String note}) {
    return ref.read(resumeRepositoryProvider).createResume(
          ref.read(uidProvider),
          title: _title.text.trim().isEmpty ? 'Imported resume' : _title.text,
          templateId: 'classic',
          content: content,
          source: VersionSource.imported,
          note: note,
        );
  }

  /// Safe fallback that never invents structure: the text goes into the Summary field.
  ResumeContent _plainTextContent() => ResumeContent(summary: _text.text.trim());

  Future<void> _importWithAi() async {
    if (!_formKey.currentState!.validate()) return;
    if (!await ensureAiConsent(context, ref)) return;
    if (!mounted) return;

    setState(() => _working = true);
    try {
      final res = await ref.read(aiRepositoryProvider).parseResume(_text.text.trim());
      if (!mounted) return;

      if (res.mock) {
        final useText = await confirmDialog(
          context,
          title: 'Demo mode',
          message: 'The AI backend has no API key, so the resume could not be organized into sections. '
              'Create the resume with your text in the Summary field so you can organize it yourself?',
          confirmLabel: 'Create anyway',
        );
        if (!useText || !mounted) return;
        final id = await _create(_plainTextContent(), note: 'Imported as plain text (demo mode)');
        if (mounted) context.pushReplacement(Routes.resumeEdit(id));
        return;
      }

      if (res.data.content.isBlank) {
        showSnack(context, 'The AI could not find resume sections. Try "Save as plain text".', error: true);
        return;
      }
      final id = await _create(res.data.content,
          note: _fileName == null ? 'Imported from pasted text (AI)' : 'Imported from $_fileName (AI)');
      if (!mounted) return;
      showSnack(context, 'Imported. Please review every section carefully.');
      context.pushReplacement(Routes.resumeEdit(id));
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _importPlain() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _working = true);
    try {
      final id = await _create(_plainTextContent(),
          note: _fileName == null ? 'Imported as plain text' : 'Imported from $_fileName as plain text');
      if (!mounted) return;
      showSnack(context, 'Created. Organize it into sections in the editor.');
      context.pushReplacement(Routes.resumeEdit(id));
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import resume')),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          ResponsiveBody(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const NoticeBanner(
                    message: 'Pick a text-based PDF, or paste your resume text. Scanned (image-only) '
                        'PDFs have no readable text and are not supported.',
                  ),
                  AppSpacing.gapLg,
                  AppButton(
                    label: _fileName == null ? 'Choose PDF file' : 'Choose a different PDF',
                    icon: Icons.upload_file_outlined,
                    secondary: true,
                    loading: _reading,
                    onPressed: _pickPdf,
                  ),
                  if (_fileName != null) ...[
                    AppSpacing.gapSm,
                    Text('Loaded: $_fileName', style: Theme.of(context).textTheme.bodySmall),
                  ],
                  AppSpacing.gapLg,
                  AppTextField(
                    controller: _title,
                    label: 'Resume name',
                    maxLength: 120,
                    validator: (v) => Validators.required(v, label: 'Name'),
                  ),
                  AppSpacing.gapMd,
                  AppTextField(
                    controller: _text,
                    label: 'Resume text (check and fix if needed)',
                    hint: 'Extracted text appears here, or paste it yourself.',
                    maxLines: 16,
                    minLines: 10,
                    maxLength: _maxChars,
                    validator: Validators.minLength(40, label: 'Resume text'),
                  ),
                  AppSpacing.gapLg,
                  AppButton(
                    label: 'Organize with AI',
                    icon: Icons.auto_awesome,
                    loading: _working,
                    onPressed: _importWithAi,
                  ),
                  AppSpacing.gapSm,
                  Text(
                    'The AI only copies what is written; fields it cannot find in your text are left empty.',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.gapMd,
                  AppButton(
                    label: 'Save as plain text (no AI)',
                    icon: Icons.notes,
                    secondary: true,
                    onPressed: _working ? null : _importPlain,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
