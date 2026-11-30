import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/error_mapper.dart';
import '../domain/resume.dart';
import '../domain/resume_content.dart';
import '../domain/resume_repository.dart';

typedef _Doc = DocumentSnapshot<Map<String, dynamic>>;

class FirestoreResumeRepository implements ResumeRepository {
  FirestoreResumeRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _resumes(String uid) =>
      _db.collection('users').doc(uid).collection('resumes');

  // ---------- mapping ----------

  DateTime _date(Object? v) => v is Timestamp ? v.toDate() : DateTime.now();

  Resume? _toResume(_Doc snap) {
    final d = snap.data();
    if (d == null) return null;
    return Resume(
      id: snap.id,
      title: (d['title'] as String?) ?? 'Untitled',
      templateId: (d['templateId'] as String?) ?? 'classic',
      content: ResumeContent.fromJson(Map<String, dynamic>.from((d['content'] as Map?) ?? {})),
      versionCount: (d['versionCount'] as num?)?.toInt() ?? 1,
      createdAt: _date(d['createdAt']),
      updatedAt: _date(d['updatedAt']),
      lastScore: (d['lastScore'] as num?)?.toInt(),
      lastScoreVersion: (d['lastScoreVersion'] as num?)?.toInt(),
      lastAnalyzedAt: d['lastAnalyzedAt'] is Timestamp ? (d['lastAnalyzedAt'] as Timestamp).toDate() : null,
    );
  }

  ResumeVersion _toVersion(QueryDocumentSnapshot<Map<String, dynamic>> snap) {
    final d = snap.data();
    return ResumeVersion(
      id: snap.id,
      number: (d['number'] as num?)?.toInt() ?? 0,
      source: VersionSource.fromName(d['source'] as String?),
      note: (d['note'] as String?) ?? '',
      content: ResumeContent.fromJson(Map<String, dynamic>.from((d['content'] as Map?) ?? {})),
      createdAt: _date(d['createdAt']),
    );
  }

  // ---------- reads ----------

  @override
  Stream<List<Resume>> watchResumes(String uid) {
    return _resumes(uid).orderBy('updatedAt', descending: true).snapshots().map(
          (q) => q.docs.map(_toResume).whereType<Resume>().toList(),
        );
  }

  @override
  Stream<Resume?> watchResume(String uid, String resumeId) {
    return _resumes(uid).doc(resumeId).snapshots().map(_toResume);
  }

  @override
  Stream<List<ResumeVersion>> watchVersions(String uid, String resumeId) {
    return _resumes(uid)
        .doc(resumeId)
        .collection('versions')
        .orderBy('number', descending: true)
        .snapshots()
        .map((q) => q.docs.map(_toVersion).toList());
  }

  // ---------- writes ----------

  @override
  Future<String> createResume(
    String uid, {
    required String title,
    required String templateId,
    required ResumeContent content,
    VersionSource source = VersionSource.created,
    String note = '',
  }) async {
    try {
      final ref = _resumes(uid).doc();
      final batch = _db.batch();
      batch.set(ref, {
        'title': title.trim(),
        'templateId': templateId,
        'content': content.toJson(),
        'versionCount': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.set(ref.collection('versions').doc(), {
        'number': 1,
        'source': source.name,
        'note': note,
        'content': content.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      return ref.id;
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<void> saveNewVersion(
    String uid,
    String resumeId, {
    required ResumeContent content,
    required VersionSource source,
    String note = '',
    String? title,
  }) async {
    try {
      final ref = _resumes(uid).doc(resumeId);
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final current = (snap.data()?['versionCount'] as num?)?.toInt() ?? 0;
        final next = current + 1;
        tx.set(ref.collection('versions').doc(), {
          'number': next,
          'source': source.name,
          'note': note,
          'content': content.toJson(),
          'createdAt': FieldValue.serverTimestamp(),
        });
        tx.update(ref, {
          'content': content.toJson(),
          'versionCount': next,
          'updatedAt': FieldValue.serverTimestamp(),
          if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        });
      });
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<void> restoreVersion(String uid, String resumeId, ResumeVersion version) {
    return saveNewVersion(
      uid,
      resumeId,
      content: version.content,
      source: VersionSource.restore,
      note: 'Restored from version ${version.number}',
    );
  }

  @override
  Future<void> updateMeta(String uid, String resumeId, {String? title, String? templateId}) async {
    try {
      await _resumes(uid).doc(resumeId).update({
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        if (templateId != null) 'templateId': templateId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<void> saveAnalysisScore(
    String uid,
    String resumeId, {
    required int score,
    required int versionNumber,
  }) async {
    try {
      // Deliberately does not touch updatedAt: analysing is not editing.
      await _resumes(uid).doc(resumeId).update({
        'lastScore': score,
        'lastScoreVersion': versionNumber,
        'lastAnalyzedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<String> duplicateResume(String uid, Resume source) {
    return createResume(
      uid,
      title: '${source.title} (copy)',
      templateId: source.templateId,
      content: source.content,
      note: 'Copy of "${source.title}"',
    );
  }

  @override
  Future<void> deleteResume(String uid, String resumeId) async {
    try {
      final ref = _resumes(uid).doc(resumeId);
      final versions = await ref.collection('versions').get();
      // Firestore batches hold at most 500 writes, so delete in chunks.
      const chunk = 400;
      for (var i = 0; i < versions.docs.length; i += chunk) {
        final batch = _db.batch();
        for (final v in versions.docs.skip(i).take(chunk)) {
          batch.delete(v.reference);
        }
        await batch.commit();
      }
      await ref.delete();
    } catch (e) {
      throw toFailure(e);
    }
  }
}
