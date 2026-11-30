import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/resume.dart';
import '../domain/resume_content.dart';
import 'resume_providers.dart';

// ---- small holders for the repeatable sections (they own their controllers) ----

List<String> _lines(String text) =>
    text.split('\n').map((l) => l.trim().replaceFirst(RegExp(r'^[-•*]\s*'), '')).where((l) => l.isNotEmpty).toList();

List<String> _splitSkills(String text) {
  final seen = <String>{};
  final out = <String>[];
  for (final s in text.split(RegExp(r'[,\n;]'))) {
    final t = s.trim();
    if (t.isNotEmpty && seen.add(t.toLowerCase())) out.add(t);
  }
  return out;
}

class _ExpCtrl {
  _ExpCtrl([ExperienceItem? e])
      : company = TextEditingController(text: e?.company ?? ''),
        title = TextEditingController(text: e?.title ?? ''),
        location = TextEditingController(text: e?.location ?? ''),
        start = TextEditingController(text: e?.start ?? ''),
        end = TextEditingController(text: e?.end ?? ''),
        bullets = TextEditingController(text: (e?.bullets ?? const []).join('\n')),
        current = e?.current ?? false;

  final TextEditingController company, title, location, start, end, bullets;
  bool current;

  ExperienceItem toItem() => ExperienceItem(
        company: company.text.trim(),
        title: title.text.trim(),
        location: location.text.trim(),
        start: start.text.trim(),
        end: current ? '' : end.text.trim(),
        current: current,
        bullets: _lines(bullets.text),
      );

  void dispose() {
    for (final c in [company, title, location, start, end, bullets]) {
      c.dispose();
    }
  }
}

class _EduCtrl {
  _EduCtrl([EducationItem? e])
      : school = TextEditingController(text: e?.school ?? ''),
        degree = TextEditingController(text: e?.degree ?? ''),
        field = TextEditingController(text: e?.field ?? ''),
        start = TextEditingController(text: e?.start ?? ''),
        end = TextEditingController(text: e?.end ?? '');

  final TextEditingController school, degree, field, start, end;

  EducationItem toItem() => EducationItem(
        school: school.text.trim(),
        degree: degree.text.trim(),
        field: field.text.trim(),
        start: start.text.trim(),
        end: end.text.trim(),
      );

  void dispose() {
    for (final c in [school, degree, field, start, end]) {
      c.dispose();
    }
  }
}

class _ProjCtrl {
  _ProjCtrl([ProjectItem? p])
      : name = TextEditingController(text: p?.name ?? ''),
        description = TextEditingController(text: p?.description ?? ''),
        link = TextEditingController(text: p?.link ?? '');

  final TextEditingController name, description, link;

  ProjectItem toItem() => ProjectItem(
        name: name.text.trim(),
        description: description.text.trim(),
        link: link.text.trim(),
      );

  void dispose() {
    for (final c in [name, description, link]) {
      c.dispose();
    }
  }
}

/// Create (resumeId == null) or edit a resume. Every save of an existing resume
/// creates a new version, so nothing is ever lost.
class ResumeEditorScreen extends ConsumerStatefulWidget {
  const ResumeEditorScreen({super.key, this.resumeId});

  final String? resumeId;

  @override
  ConsumerState<ResumeEditorScreen> createState() => _ResumeEditorScreenState();
}

class _ResumeEditorScreenState extends ConsumerState<ResumeEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  final _title = TextEditingController();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _location = TextEditingController();
  final _headline = TextEditingController();
  final _links = TextEditingController();
  final _summary = TextEditingController();
  final _skills = TextEditingController();
  final _certs = TextEditingController();

  final List<_ExpCtrl> _experience = [];
  final List<_EduCtrl> _education = [];
  final List<_ProjCtrl> _projects = [];

  bool _loading = false;
  bool _saving = false;
  bool _dirty = false;
  String? _loadError;
  Resume? _original;

  bool get _isNew => widget.resumeId == null;

  @override
  void initState() {
    super.initState();
    if (_isNew) {
      _title.text = 'My Resume';
      _experience.add(_ExpCtrl());
      _education.add(_EduCtrl());
    } else {
      _loading = true;
      _load();
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _fullName, _email, _phone, _location, _headline, _links, _summary, _skills, _certs]) {
      c.dispose();
    }
    for (final e in _experience) {
      e.dispose();
    }
    for (final e in _education) {
      e.dispose();
    }
    for (final p in _projects) {
      p.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await ref.read(resumeProvider(widget.resumeId!).future);
      if (!mounted) return;
      if (r == null) {
        setState(() {
          _loading = false;
          _loadError = 'This resume no longer exists.';
        });
        return;
      }
      _original = r;
      final c = r.content;
      _title.text = r.title;
      _fullName.text = c.fullName;
      _email.text = c.email;
      _phone.text = c.phone;
      _location.text = c.location;
      _headline.text = c.headline;
      _links.text = c.links.join('\n');
      _summary.text = c.summary;
      _skills.text = c.skills.join(', ');
      _certs.text = c.certifications.join('\n');
      _experience.addAll(c.experience.map(_ExpCtrl.new));
      _education.addAll(c.education.map(_EduCtrl.new));
      _projects.addAll(c.projects.map(_ProjCtrl.new));
      setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = 'Could not load this resume.';
        });
      }
    }
  }

  ResumeContent _buildContent() => ResumeContent(
        fullName: _fullName.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        location: _location.text.trim(),
        headline: _headline.text.trim(),
        links: _lines(_links.text),
        summary: _summary.text.trim(),
        experience: _experience.map((e) => e.toItem()).where((e) => !e.isEmpty).toList(),
        education: _education.map((e) => e.toItem()).where((e) => !e.isEmpty).toList(),
        skills: _splitSkills(_skills.text),
        projects: _projects.map((p) => p.toItem()).where((p) => !p.isEmpty).toList(),
        certifications: _lines(_certs.text),
      );

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      showSnack(context, 'Please fix the highlighted fields.', error: true);
      return;
    }
    final content = _buildContent();
    if (content.isBlank) {
      showSnack(context, 'Add some content before saving.', error: true);
      return;
    }

    final repo = ref.read(resumeRepositoryProvider);
    final uid = ref.read(uidProvider);

    try {
      if (_isNew) {
        setState(() => _saving = true);
        final id = await repo.createResume(uid,
            title: _title.text, templateId: 'classic', content: content);
        if (!mounted) return;
        showSnack(context, 'Resume created');
        context.pushReplacement(Routes.resumeDetail(id));
        return;
      }

      final unchanged = _original != null &&
          jsonEncode(_original!.content.toJson()) == jsonEncode(content.toJson()) &&
          _original!.title == _title.text.trim();
      if (unchanged) {
        showSnack(context, 'No changes to save.');
        return;
      }

      final note = await promptDialog(
        context,
        title: 'Save new version',
        hint: 'What changed? (optional)',
        confirmLabel: 'Save',
      );
      if (note == null || !mounted) return; // user cancelled

      setState(() => _saving = true);
      await repo.saveNewVersion(
        uid,
        widget.resumeId!,
        content: content,
        source: VersionSource.manual,
        note: note,
        title: _title.text,
      );
      if (!mounted) return;
      showSnack(context, 'Saved as a new version');
      _leaveWithoutPrompt();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDiscard() async {
    final ok = await confirmDialog(
      context,
      title: 'Discard changes?',
      message: 'You have unsaved changes that will be lost.',
      confirmLabel: 'Discard',
      destructive: true,
    );
    if (!ok || !mounted) return;
    _leaveWithoutPrompt();
  }

  /// Closes the screen without the "discard changes" prompt (after saving or discarding).
  void _leaveWithoutPrompt() {
    setState(() => _dirty = false);
    // Wait one frame so PopScope sees canPop == true.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isNew ? 'New resume' : 'Edit resume'),
          actions: [
            TextButton(
              onPressed: _saving || _loading ? null : _save,
              child: const Text('Save'),
            ),
          ],
        ),
        body: _loading
            ? const LoadingView()
            : _loadError != null
                ? EmptyView(
                    icon: Icons.error_outline,
                    title: _loadError!,
                    message: 'Go back and try again.',
                    actionLabel: 'Back',
                    onAction: () => context.pop(),
                  )
                : _buildForm(),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      onChanged: _markDirty,
      child: ListView(
        children: [
          ResponsiveBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionCard(
                  title: 'Resume name',
                  child: AppTextField(
                    controller: _title,
                    label: 'Name (only you see this)',
                    maxLength: 120,
                    validator: (v) => Validators.required(v, label: 'Name'),
                  ),
                ),
                AppSpacing.gapLg,
                SectionCard(
                  title: 'Contact',
                  child: Column(
                    children: [
                      AppTextField(controller: _fullName, label: 'Full name', maxLength: 120),
                      AppSpacing.gapMd,
                      AppTextField(controller: _headline, label: 'Headline (e.g. Flutter Developer)', maxLength: 160),
                      AppSpacing.gapMd,
                      AppTextField(
                        controller: _email,
                        label: 'Email',
                        keyboardType: TextInputType.emailAddress,
                        validator: Validators.optionalEmail,
                      ),
                      AppSpacing.gapMd,
                      AppTextField(controller: _phone, label: 'Phone', keyboardType: TextInputType.phone, maxLength: 40),
                      AppSpacing.gapMd,
                      AppTextField(controller: _location, label: 'Location', maxLength: 120),
                      AppSpacing.gapMd,
                      AppTextField(
                        controller: _links,
                        label: 'Links (one per line)',
                        hint: 'linkedin.com/in/you\ngithub.com/you',
                        maxLines: 3,
                        minLines: 2,
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapLg,
                SectionCard(
                  title: 'Summary',
                  child: AppTextField(
                    controller: _summary,
                    label: 'Professional summary',
                    hint: '2-3 sentences about your background. Only facts that are true.',
                    maxLines: 6,
                    minLines: 4,
                    maxLength: 2000,
                  ),
                ),
                AppSpacing.gapLg,
                _repeatable(
                  title: 'Experience',
                  addLabel: 'Add experience',
                  onAdd: () => setState(() {
                    _experience.add(_ExpCtrl());
                    _dirty = true;
                  }),
                  children: [
                    for (var i = 0; i < _experience.length; i++)
                      _experienceCard(i, _experience[i]),
                  ],
                ),
                AppSpacing.gapLg,
                _repeatable(
                  title: 'Education',
                  addLabel: 'Add education',
                  onAdd: () => setState(() {
                    _education.add(_EduCtrl());
                    _dirty = true;
                  }),
                  children: [
                    for (var i = 0; i < _education.length; i++) _educationCard(i, _education[i]),
                  ],
                ),
                AppSpacing.gapLg,
                SectionCard(
                  title: 'Skills',
                  child: AppTextField(
                    controller: _skills,
                    label: 'Skills (separate with commas)',
                    hint: 'Dart, Flutter, SQL',
                    maxLines: 4,
                    minLines: 2,
                  ),
                ),
                AppSpacing.gapLg,
                _repeatable(
                  title: 'Projects',
                  addLabel: 'Add project',
                  onAdd: () => setState(() {
                    _projects.add(_ProjCtrl());
                    _dirty = true;
                  }),
                  children: [
                    for (var i = 0; i < _projects.length; i++) _projectCard(i, _projects[i]),
                  ],
                ),
                AppSpacing.gapLg,
                SectionCard(
                  title: 'Certifications',
                  child: AppTextField(
                    controller: _certs,
                    label: 'One per line',
                    maxLines: 4,
                    minLines: 2,
                  ),
                ),
                AppSpacing.gapXl,
                AppButton(
                  label: _isNew ? 'Create resume' : 'Save as new version',
                  icon: Icons.save_outlined,
                  loading: _saving,
                  onPressed: _save,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _repeatable({
    required String title,
    required String addLabel,
    required VoidCallback onAdd,
    required List<Widget> children,
  }) {
    return SectionCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (children.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text('Nothing added yet.', style: Theme.of(context).textTheme.bodySmall),
            ),
          ...children,
          AppButton(label: addLabel, icon: Icons.add, secondary: true, onPressed: onAdd),
        ],
      ),
    );
  }

  Widget _entryFrame({required VoidCallback onRemove, required List<Widget> fields}) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              onPressed: onRemove,
            ),
          ),
          for (final f in fields) ...[f, AppSpacing.gapMd],
        ],
      ),
    );
  }

  Widget _experienceCard(int i, _ExpCtrl e) {
    return _entryFrame(
      onRemove: () => setState(() {
        _experience.removeAt(i).dispose();
        _dirty = true;
      }),
      fields: [
        AppTextField(controller: e.title, label: 'Job title'),
        AppTextField(controller: e.company, label: 'Company'),
        AppTextField(controller: e.location, label: 'Location'),
        Row(
          children: [
            Expanded(child: AppTextField(controller: e.start, label: 'Start', hint: 'Jan 2022')),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: AppTextField(
                controller: e.end,
                label: 'End',
                hint: 'Mar 2024',
                enabled: !e.current,
              ),
            ),
          ],
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('I currently work here'),
          value: e.current,
          onChanged: (v) => setState(() {
            e.current = v ?? false;
            _dirty = true;
          }),
        ),
        AppTextField(
          controller: e.bullets,
          label: 'Achievements / responsibilities (one per line)',
          hint: 'Describe what you actually did. Add numbers only if they are accurate.',
          maxLines: 8,
          minLines: 4,
        ),
      ],
    );
  }

  Widget _educationCard(int i, _EduCtrl e) {
    return _entryFrame(
      onRemove: () => setState(() {
        _education.removeAt(i).dispose();
        _dirty = true;
      }),
      fields: [
        AppTextField(controller: e.school, label: 'School / University'),
        AppTextField(controller: e.degree, label: 'Degree', hint: 'BSc'),
        AppTextField(controller: e.field, label: 'Field of study'),
        Row(
          children: [
            Expanded(child: AppTextField(controller: e.start, label: 'Start')),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: AppTextField(controller: e.end, label: 'End')),
          ],
        ),
      ],
    );
  }

  Widget _projectCard(int i, _ProjCtrl p) {
    return _entryFrame(
      onRemove: () => setState(() {
        _projects.removeAt(i).dispose();
        _dirty = true;
      }),
      fields: [
        AppTextField(controller: p.name, label: 'Project name'),
        AppTextField(controller: p.link, label: 'Link (optional)'),
        AppTextField(
          controller: p.description,
          label: 'Description',
          maxLines: 5,
          minLines: 3,
          maxLength: 800,
        ),
      ],
    );
  }
}
