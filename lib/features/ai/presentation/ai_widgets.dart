import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dialogs.dart';

/// Copies [text] to the clipboard and confirms with a snack bar.
Future<void> copyText(BuildContext context, String text, {String label = 'Copied to clipboard'}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showSnack(context, label);
}

/// Honesty warnings shown under generated text:
/// placeholders the user must fill in, and numbers that are not in their resume.
class GenerationWarnings extends StatelessWidget {
  const GenerationWarnings({
    super.key,
    this.placeholders = const [],
    this.unverifiedNumbers = const [],
  });

  final List<String> placeholders;
  final List<String> unverifiedNumbers;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    if (placeholders.isNotEmpty) {
      items.add(NoticeBanner.warning(
        message: 'Replace these placeholders with real details before using the text: '
            '${placeholders.join(', ')}',
      ));
    }
    if (unverifiedNumbers.isNotEmpty) {
      items.add(NoticeBanner.warning(
        message: 'These numbers were not found in your resume: ${unverifiedNumbers.join(', ')}. '
            'Remove them or keep them only if they are true.',
      ));
    }
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final w in items) ...[w, AppSpacing.gapMd],
      ],
    );
  }
}

/// A card that shows a labelled block of text with a copy button.
class CopyableBlock extends StatelessWidget {
  const CopyableBlock({super.key, required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: title,
      trailing: IconButton(
        tooltip: 'Copy',
        icon: const Icon(Icons.copy),
        onPressed: () => copyText(context, text),
      ),
      child: SelectableText(text, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}
