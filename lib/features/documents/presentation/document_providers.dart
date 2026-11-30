import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/firestore_document_repository.dart';
import '../domain/document_repository.dart';
import '../domain/saved_document.dart';

final documentRepositoryProvider = Provider<DocumentRepository>(
  (ref) => FirestoreDocumentRepository(ref.watch(firestoreProvider)),
);

final documentsProvider = StreamProvider<List<SavedDocument>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return const Stream<List<SavedDocument>>.empty();
  return ref.watch(documentRepositoryProvider).watchDocuments(user.uid);
});
