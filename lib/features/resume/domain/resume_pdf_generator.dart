import 'dart:typed_data';

import 'resume_content.dart';
import 'resume_template.dart';

/// Turns resume content into PDF bytes using a template.
abstract class ResumePdfGenerator {
  Future<Uint8List> generate(ResumeContent content, ResumeTemplate template);
}
