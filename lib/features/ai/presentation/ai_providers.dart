import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../data/callable_ai_repository.dart';
import '../domain/ai_repository.dart';

final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => CallableAiRepository(ref.watch(functionsProvider)),
);
