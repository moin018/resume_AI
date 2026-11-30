import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/resume.dart';
import '../domain/text_diff.dart';
import 'resume_providers.dart';

/// Shows what changed between two versions, line by line.
class CompareScreen extends ConsumerStatefulWidget {
  const CompareScreen({super.key, required this.resumeId, this.fromId, this.toId});

  final String resumeId;
  final String? fromId;
  final String? toId;

  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen> {
  String? _fromId;
  String? _toId;
  bool _showUnchanged = true;

  ResumeVersion? _find(List<ResumeVersion> list, String? id) {
    for (final v in list) {
      if (v.id == id) return v;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(versionsProvider(widget.resumeId));

    return Scaffold(
      appBar: AppBar(title: const Text('Compare versions')),
      body: AsyncValueView<List<ResumeVersion>>(
        value: async,
        onRetry: () => ref.invalidate(versionsProvider(widget.resumeId)),
        builder: (versions) {
          if (versions.length < 2) {
            return const EmptyView(
              icon: Icons.compare,
              title: 'Nothing to compare yet',
              message: 'Save at least two versions of this resume to compare them.',
            );
          }
          final from = _find(versions, _fromId ?? widget.fromId) ?? versions[1];
          final to = _find(versions, _toId ?? widget.toId) ?? versions[0];
          final diff = TextDiff.compare(from.content.toPlainText(), to.content.toPlainText());
          final lines = _showUnchanged
              ? diff.lines
              : diff.lines.where((l) => l.type != DiffType.same).toList();

          return ListView(
            children: [
              ResponsiveBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _picker('From (older)', from, versions,
                              (v) => setState(() => _fromId = v.id)),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _picker(
                              'To (newer)', to, versions, (v) => setState(() => _toId = v.id)),
                        ),
                      ],
                    ),
                    AppSpacing.gapLg,
                    Row(
                      children: [
                        _CountChip(label: '+${diff.added} added', color: AppColors.success, bg: AppColors.successSoft),
                        const SizedBox(width: AppSpacing.sm),
                        _CountChip(label: '-${diff.removed} removed', color: AppColors.danger, bg: AppColors.dangerSoft),
                      ],
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show unchanged lines'),
                      value: _showUnchanged,
                      onChanged: (v) => setState(() => _showUnchanged = v),
                    ),
                    if (from.id == to.id)
                      const NoticeBanner(message: 'You selected the same version twice.')
                    else if (!diff.hasChanges)
                      const NoticeBanner(message: 'These two versions have identical content.')
                    else
                      SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [for (final l in lines) _DiffRow(line: l)],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _picker(
    String label,
    ResumeVersion value,
    List<ResumeVersion> all,
    ValueChanged<ResumeVersion> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      key: ValueKey('$label-${value.id}'),
      initialValue: value.id,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final v in all) DropdownMenuItem(value: v.id, child: Text('Version ${v.number}')),
      ],
      onChanged: (id) {
        final v = _find(all, id);
        if (v != null) onChanged(v);
      },
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.label, required this.color, required this.bg});

  final String label;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
    );
  }
}

class _DiffRow extends StatelessWidget {
  const _DiffRow({required this.line});

  final DiffLine line;

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final String prefix;
    switch (line.type) {
      case DiffType.added:
        bg = AppColors.successSoft;
        fg = AppColors.success;
        prefix = '+ ';
      case DiffType.removed:
        bg = AppColors.dangerSoft;
        fg = AppColors.danger;
        prefix = '- ';
      case DiffType.same:
        bg = Colors.transparent;
        fg = AppColors.textMuted;
        prefix = '  ';
    }
    return Container(
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text('$prefix${line.text}', style: TextStyle(color: fg, height: 1.35)),
    );
  }
}
