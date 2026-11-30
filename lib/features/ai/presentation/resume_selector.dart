import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../resume/domain/resume.dart';
import '../../resume/presentation/resume_providers.dart';

/// Dropdown to choose which saved resume a tool should use.
/// Reports the chosen (always up-to-date) resume through [onChanged];
/// reports `null` when the user has no resumes yet.
class ResumeSelector extends ConsumerStatefulWidget {
  const ResumeSelector({super.key, this.initialResumeId, required this.onChanged});

  final String? initialResumeId;
  final ValueChanged<Resume?> onChanged;

  @override
  ConsumerState<ResumeSelector> createState() => _ResumeSelectorState();
}

class _ResumeSelectorState extends ConsumerState<ResumeSelector> {
  String? _selectedId;
  Resume? _reported;
  bool _reportedOnce = false;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.initialResumeId;
  }

  /// Tell the parent about the selection once the frame is done (never during build).
  void _report(Resume? resume) {
    if (_reportedOnce && identical(_reported, resume)) return;
    _reported = resume;
    _reportedOnce = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onChanged(resume);
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(resumesProvider);

    return async.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => const NoticeBanner.warning(message: 'Could not load your resumes.'),
      data: (resumes) {
        if (resumes.isEmpty) {
          _report(null);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const NoticeBanner.warning(message: 'You need a resume first.'),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => context.push(Routes.resumeNew),
                child: const Text('Create a resume'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => context.push(Routes.resumeImport),
                child: const Text('Import a PDF'),
              ),
            ],
          );
        }

        final selected = resumes.firstWhere(
          (r) => r.id == _selectedId,
          orElse: () => resumes.first,
        );
        _selectedId = selected.id;
        _report(selected);

        return DropdownButtonFormField<String>(
          // initialValue only applies once, so a new key rebuilds the field when the resume changes.
          key: ValueKey(selected.id),
          initialValue: selected.id,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Resume to use'),
          items: [
            for (final r in resumes)
              DropdownMenuItem(
                value: r.id,
                child: Text('${r.title}  (v${r.versionCount})', overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (id) {
            if (id != null) setState(() => _selectedId = id);
          },
        );
      },
    );
  }
}
