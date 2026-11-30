import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/dialogs.dart';
import '../../auth/presentation/auth_providers.dart';
import 'profile_providers.dart';

/// Returns true when the user has allowed AI processing (asking them first if needed).
/// Every AI screen calls this before sending anything to the backend.
Future<bool> ensureAiConsent(BuildContext context, WidgetRef ref) async {
  final profile = ref.read(profileProvider).valueOrNull;
  if (profile != null && profile.aiConsent) return true;

  final accepted = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Allow AI processing?'),
      content: const SingleChildScrollView(
        child: Text(
          'To analyze or improve your resume, ResumeAI sends the text you choose '
          '(for example your resume or a job description) to our secure server, which '
          'forwards it to an AI provider to produce the result.\n\n'
          '• The text is processed by the AI provider configured by the app owner, '
          'under that provider\'s terms.\n'
          '• ResumeAI does not save your chat messages.\n'
          '• You can turn this off any time in Profile > Privacy.\n\n'
          'AI suggestions can be wrong. Always review them before using them.',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Not now')),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
          child: const Text('Allow'),
        ),
      ],
    ),
  );

  if (accepted != true) return false;
  try {
    await ref.read(profileRepositoryProvider).setAiConsent(ref.read(uidProvider), true);
    return true;
  } catch (e) {
    if (context.mounted) showErrorSnack(context, e);
    return false;
  }
}
