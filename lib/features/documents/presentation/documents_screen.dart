import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/saved_document.dart';
import 'document_providers.dart';

/// Saved cover letters and LinkedIn texts.
class DocumentsScreen extends ConsumerWidget {
  const DocumentsScreen({super.key});

  Future<void> _delete(BuildContext context, WidgetRef ref, SavedDocument d) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete "${d.title}"?',
      message: 'This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(documentRepositoryProvider).deleteDocument(ref.read(uidProvider), d.id);
      if (context.mounted) showSnack(context, 'Deleted');
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  void _open(BuildContext context, WidgetRef ref, SavedDocument d) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            Text(d.title, style: Theme.of(ctx).textTheme.titleLarge),
            Text('${d.type.label} · ${formatDateTime(d.createdAt)}',
                style: Theme.of(ctx).textTheme.bodySmall),
            AppSpacing.gapLg,
            SelectableText(d.body, style: Theme.of(ctx).textTheme.bodyMedium),
            AppSpacing.gapXl,
            AppButton(
              label: 'Copy text',
              icon: Icons.copy,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: d.body));
                if (ctx.mounted) showSnack(ctx, 'Copied to clipboard');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(documentsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Saved documents')),
      body: AsyncValueView<List<SavedDocument>>(
        value: docs,
        onRetry: () => ref.invalidate(documentsProvider),
        builder: (list) {
          if (list.isEmpty) {
            return const EmptyView(
              icon: Icons.folder_open_outlined,
              title: 'Nothing saved yet',
              message: 'Cover letters and LinkedIn texts you save will appear here.',
            );
          }
          return ListView.separated(
            padding: AppSpacing.screen,
            itemCount: list.length,
            separatorBuilder: (_, __) => AppSpacing.gapMd,
            itemBuilder: (context, i) {
              final d = list[i];
              return Card(
                child: ListTile(
                  onTap: () => _open(context, ref, d),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.blueSoft,
                    child: Icon(
                      d.type == DocumentType.coverLetter ? Icons.mail_outline : Icons.work_outline,
                      color: AppColors.navy,
                    ),
                  ),
                  title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${d.type.label} · ${formatDate(d.createdAt)}'),
                  trailing: IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(context, ref, d),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
