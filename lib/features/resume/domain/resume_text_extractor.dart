import 'dart:typed_data';

/// Reads plain text out of an uploaded file.
abstract class ResumeTextExtractor {
  /// Throws an AppFailure with a friendly message when the file can not be read.
  Future<String> extractFromPdf(Uint8List bytes);
}
