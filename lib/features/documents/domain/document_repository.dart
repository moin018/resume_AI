import 'saved_document.dart';

abstract class DocumentRepository {
  Stream<List<SavedDocument>> watchDocuments(String uid);

  Future<void> saveDocument(
    String uid, {
    required DocumentType type,
    required String title,
    required String body,
  });

  Future<void> deleteDocument(String uid, String documentId);
}
