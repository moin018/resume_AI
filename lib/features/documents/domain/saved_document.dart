enum DocumentType {
  coverLetter('cover_letter', 'Cover letter'),
  linkedin('linkedin', 'LinkedIn');

  const DocumentType(this.value, this.label);

  /// Stored in Firestore (also checked by the security rules).
  final String value;
  final String label;

  static DocumentType fromValue(String? v) =>
      DocumentType.values.firstWhere((t) => t.value == v, orElse: () => DocumentType.coverLetter);
}

class SavedDocument {
  const SavedDocument({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final DocumentType type;
  final String title;
  final String body;
  final DateTime createdAt;
}
