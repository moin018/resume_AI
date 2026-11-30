import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/firestore_profile_repository.dart';
import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => FirestoreProfileRepository(ref.watch(firestoreProvider)),
);

/// Live profile of the signed-in user (defaults when the document does not exist yet).
final profileProvider = StreamProvider<UserProfile>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return const Stream<UserProfile>.empty();
  return ref.watch(profileRepositoryProvider).watchProfile(user.uid);
});
