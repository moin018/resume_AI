import 'resume_content.dart';

/// Why a version was created. Shown in the history list.
enum VersionSource {
  created('Created'),
  manual('Edited'),
  aiImprove('AI improvement applied'),
  restore('Restored'),
  imported('Imported from PDF');

  const VersionSource(this.label);

  final String label;

  static VersionSource fromName(String? name) =>
      VersionSource.values.firstWhere((v) => v.name == name, orElse: () => VersionSource.manual);
}

class Resume {
  const Resume({
    required this.id,
    required this.title,
    required this.templateId,
    required this.content,
    required this.versionCount,
    required this.createdAt,
    required this.updatedAt,
    this.lastScore,
    this.lastScoreVersion,
    this.lastAnalyzedAt,
  });

  final String id;
  final String title;
  final String templateId;
  final ResumeContent content;
  final int versionCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Latest AI estimate (0-100) and the version number it was computed for.
  final int? lastScore;
  final int? lastScoreVersion;
  final DateTime? lastAnalyzedAt;

  /// The score is outdated when the resume changed after it was analyzed.
  bool get scoreIsStale => lastScoreVersion != null && lastScoreVersion != versionCount;
}

class ResumeVersion {
  const ResumeVersion({
    required this.id,
    required this.number,
    required this.source,
    required this.note,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final int number;
  final VersionSource source;
  final String note;
  final ResumeContent content;
  final DateTime createdAt;
}
