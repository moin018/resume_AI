
import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/resume_text_extractor.dart';

/// Top-level so it can run in a background isolate with `compute`.
String _extractInBackground(Uint8List bytes) {
  final document = PdfDocument(inputBytes: bytes);
  try {
    return PdfTextExtractor(document).extractText();
  } finally {
    document.dispose();
  }
}

class SyncfusionPdfTextExtractor implements ResumeTextExtractor {
  static const int _maxBytes = 8 * 1024 * 1024; // 8 MB

  @override
  Future<String> extractFromPdf(Uint8List bytes) async {
    if (bytes.isEmpty) throw const AppFailure('That file is empty.');
    if (bytes.length > _maxBytes) {
      throw const AppFailure('That PDF is larger than 8 MB. Please choose a smaller file.');
    }

    String text;
    try {
      text = await compute(_extractInBackground, bytes);
    } catch (_) {
      throw const AppFailure(
        'Could not read that PDF. It may be password-protected or damaged.',
      );
    }

    final cleaned = text
        .replaceAll('\r', '')
        .replaceAll(RegExp(r'[ \t]+\n'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();

    if (cleaned.length < 40) {
      throw const AppFailure(
        'No selectable text was found. Scanned or image-only PDFs are not supported. '
        'Please paste the text instead.',
      );
    }
    return cleaned;
  }
}
