import 'resume.dart';
import 'resume_content.dart';

/// Storage contract for resumes and their immutable version history.
abstract class ResumeRepository {
  Stream<List<Resume>> watchResumes(String uid);

  Stream<Resume?> watchResume(String uid, String resumeId);

  /// Newest first.
  Stream<List<ResumeVersion>> watchVersions(String uid, String resumeId);

  /// Creates the resume and its version #1. Returns the new resume id.
  Future<String> createResume(
    String uid, {
    required String title,
    required String templateId,
    required ResumeContent content,
    VersionSource source = VersionSource.created,
    String note = '',
  });

  /// Stores [content] as a new immutable version and makes it the current content.
  Future<void> saveNewVersion(
    String uid,
    String resumeId, {
    required ResumeContent content,
    required VersionSource source,
    String note = '',
    String? title,
  });

  Future<void> restoreVersion(String uid, String resumeId, ResumeVersion version);

  Future<void> updateMeta(String uid, String resumeId, {String? title, String? templateId});

  Future<void> saveAnalysisScore(String uid, String resumeId, {required int score, required int versionNumber});

  Future<String> duplicateResume(String uid, Resume source);

  /// Deletes the resume and every version.
  Future<void> deleteResume(String uid, String resumeId);
}
