import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_mapper.dart';
import '../../profile/presentation/consent_dialog.dart';
import '../domain/ai_models.dart';

/// Shared "run an AI request" behaviour for tool screens:
/// asks for consent, shows loading, stores the result or a friendly error.
///
/// Usage: `class _MyState extends ConsumerState<My> with AiRunMixin<My, MyResult>`
/// then call `run(() => repo.something(...))`.
mixin AiRunMixin<W extends ConsumerStatefulWidget, T> on ConsumerState<W> {
  bool loading = false;
  AiResponse<T>? response;
  String? errorMessage;

  /// True when the current result came from demo mode.
  bool get isDemo => response?.mock == true;

  /// Returns true when the request completed with a result.
  Future<bool> run(Future<AiResponse<T>> Function() job) async {
    if (loading) return false;
    if (!await ensureAiConsent(context, ref)) return false;
    if (!mounted) return false;

    setState(() {
      loading = true;
      errorMessage = null;
    });
    try {
      final result = await job();
      if (!mounted) return false;
      setState(() => response = result);
      return true;
    } catch (e) {
      if (mounted) setState(() => errorMessage = toFailure(e).message);
      return false;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
}
