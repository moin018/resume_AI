import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/resume.dart';
import '../domain/resume_template.dart';
import 'resume_providers.dart';

/// Live PDF preview with built-in Share / Print / Save actions (from the `printing` package).
class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key, required this.resumeId});

  final String resumeId;

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  String? _templateId; // null until the user picks one: then it overrides the saved choice

  Future<void> _pick(Resume r, String id) async {
    setState(() => _templateId = id);
    try {
      await ref.read(resumeRepositoryProvider).updateMeta(ref.read(uidProvider), r.id, templateId: id);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  String _fileName(Resume r) {
    final base = (r.content.fullName.isNotEmpty ? r.content.fullName : r.title)
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    return '${base.isEmpty ? 'Resume' : base}_Resume.pdf';
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(resumeProvider(widget.resumeId));

    return Scaffold(
      appBar: AppBar(title: const Text('Export PDF')),
      body: AsyncValueView<Resume?>(
        value: async,
        onRetry: () => ref.invalidate(resumeProvider(widget.resumeId)),
        builder: (r) {
          if (r == null) {
            return const EmptyView(
              icon: Icons.search_off,
              title: 'Resume not found',
              message: 'It may have been deleted.',
            );
          }
          if (r.content.isBlank) {
            return EmptyView(
              icon: Icons.edit_note,
              title: 'Nothing to export yet',
              message: 'Add some content to this resume first.',
              actionLabel: 'Edit resume',
              onAction: () => context.pushReplacement(Routes.resumeEdit(r.id)),
            );
          }

          final template = ResumeTemplate.byId(_templateId ?? r.templateId);
          final generator = ref.read(resumePdfGeneratorProvider);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedButton<String>(
                      segments: [
                        for (final t in ResumeTemplate.all)
                          ButtonSegment(value: t.id, label: Text(t.name)),
                      ],
                      selected: {template.id},
                      onSelectionChanged: (s) => _pick(r, s.first),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(template.description, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: AppSpacing.xs),
                    const NoticeBanner(
                      message: 'Use the buttons under the preview to share, save or print the PDF.',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PdfPreview(
                  // A new key rebuilds the PDF when the template or content changes.
                  key: ValueKey('${template.id}-${r.versionCount}'),
                  build: (_) => generator.generate(r.content, template),
                  pdfFileName: _fileName(r),
                  canChangePageFormat: false,
                  canChangeOrientation: false,
                  canDebug: false,
                  allowPrinting: true,
                  allowSharing: true,
                  loadingWidget: const LoadingView(message: 'Building PDF…'),
                  onError: (context, error) => ErrorView(error: error),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
