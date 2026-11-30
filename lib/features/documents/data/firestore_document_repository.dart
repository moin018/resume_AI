import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../domain/document_repository.dart';
import '../domain/saved_document.dart';

class FirestoreDocumentRepository implements DocumentRepository {
  FirestoreDocumentRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('documents');

  @override
  Stream<List<SavedDocument>> watchDocuments(String uid) {
    return _col(uid).orderBy('createdAt', descending: true).snapshots().map(
          (q) => q.docs.map((d) {
            final data = d.data();
            final created = data['createdAt'];
            return SavedDocument(
              id: d.id,
              type: DocumentType.fromValue(data['type'] as String?),
              title: (data['title'] as String?) ?? 'Untitled',
              body: (data['body'] as String?) ?? '',
              createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
            );
          }).toList(),
        );
  }

  @override
  Future<void> saveDocument(
    String uid, {
    required DocumentType type,
    required String title,
    required String body,
  }) async {
    // Mirrors the security rules (title <= 160, body <= 20000) for a friendlier message.
    if (body.trim().isEmpty) throw const AppFailure('There is nothing to save.');
    if (body.length > 20000) throw const AppFailure('That text is too long to save (20,000 characters max).');
    try {
      await _col(uid).add({
        'type': type.value,
        'title': title.trim().length > 160 ? title.trim().substring(0, 160) : title.trim(),
        'body': body,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<void> deleteDocument(String uid, String documentId) async {
    try {
      await _col(uid).doc(documentId).delete();
    } catch (e) {
      throw toFailure(e);
    }
  }
}
