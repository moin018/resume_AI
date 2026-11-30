import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/firestore_resume_repository.dart';
import '../data/pdf_resume_generator.dart';
import '../data/pdf_text_extractor.dart';
import '../domain/resume.dart';
import '../domain/resume_pdf_generator.dart';
import '../domain/resume_repository.dart';
import '../domain/resume_text_extractor.dart';

final resumeRepositoryProvider = Provider<ResumeRepository>(
  (ref) => FirestoreResumeRepository(ref.watch(firestoreProvider)),
);

final resumeTextExtractorProvider = Provider<ResumeTextExtractor>(
  (ref) => SyncfusionPdfTextExtractor(),
);

final resumePdfGeneratorProvider = Provider<ResumePdfGenerator>(
  (ref) => PdfPackageResumeGenerator(),
);

/// All resumes of the signed-in user, most recently edited first.
final resumesProvider = StreamProvider<List<Resume>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return const Stream<List<Resume>>.empty();
  return ref.watch(resumeRepositoryProvider).watchResumes(user.uid);
});

final resumeProvider = StreamProvider.family<Resume?, String>((ref, id) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return const Stream<Resume?>.empty();
  return ref.watch(resumeRepositoryProvider).watchResume(user.uid, id);
});

final versionsProvider = StreamProvider.family<List<ResumeVersion>, String>((ref, id) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return const Stream<List<ResumeVersion>>.empty();
  return ref.watch(resumeRepositoryProvider).watchVersions(user.uid, id);
});
