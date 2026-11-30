import '../../../core/utils/json_utils.dart';
import '../../resume/domain/resume_content.dart';

/// Wraps any AI result with the flag that says it came from DEMO MODE
/// (the backend has no API key). Demo results must never be treated as real.
class AiResponse<T> {
  const AiResponse({required this.data, required this.mock});

  final T data;
  final bool mock;
}

class SectionScore {
  const SectionScore({required this.name, required this.score, required this.feedback});

  final String name;
  final int score;
  final String feedback;

  factory SectionScore.fromJson(Map<String, dynamic> j) => SectionScore(
        name: asString(j['name']),
        score: asInt(j['score']),
        feedback: asString(j['feedback']),
      );
}

class AnalysisResult {
  const AnalysisResult({
    required this.score,
    required this.summary,
    required this.strengths,
    required this.weaknesses,
    required this.sections,
    required this.atsIssues,
    required this.suggestions,
  });

  final int score;
  final String summary;
  final List<String> strengths;
  final List<String> weaknesses;
  final List<SectionScore> sections;
  final List<String> atsIssues;
  final List<String> suggestions;

  factory AnalysisResult.fromJson(Map<String, dynamic> j) => AnalysisResult(
        score: asInt(j['score']).clamp(0, 100),
        summary: asString(j['summary']),
        strengths: asStringList(j['strengths']),
        weaknesses: asStringList(j['weaknesses']),
        sections: asMapList(j['sections']).map(SectionScore.fromJson).toList(),
        atsIssues: asStringList(j['atsIssues']),
        suggestions: asStringList(j['suggestions']),
      );
}

class Improvement {
  const Improvement({
    required this.section,
    required this.original,
    required this.improved,
    required this.reason,
    required this.unverifiedNumbers,
  });

  final String section;
  final String original;
  final String improved;
  final String reason;

  /// Numbers in [improved] that do not appear in the user's resume. Must be verified.
  final List<String> unverifiedNumbers;

  bool get needsVerification => unverifiedNumbers.isNotEmpty;

  factory Improvement.fromJson(Map<String, dynamic> j) => Improvement(
        section: asString(j['section']),
        original: asString(j['original']),
        improved: asString(j['improved']),
        reason: asString(j['reason']),
        unverifiedNumbers: asStringList(j['unverifiedNumbers']),
      );
}

class ImproveResult {
  const ImproveResult({
    required this.summary,
    required this.improvements,
    required this.unverifiedClaims,
    required this.notes,
  });

  final String summary;
  final List<Improvement> improvements;
  final List<String> unverifiedClaims;
  final List<String> notes;

  factory ImproveResult.fromJson(Map<String, dynamic> j) => ImproveResult(
        summary: asString(j['summary']),
        improvements: asMapList(j['improvements']).map(Improvement.fromJson).toList(),
        unverifiedClaims: asStringList(j['unverifiedClaims']),
        notes: asStringList(j['notes']),
      );
}

class MatchResult {
  const MatchResult({
    required this.matchScore,
    required this.summary,
    required this.matchedKeywords,
    required this.missingKeywords,
    required this.recommendations,
  });

  final int matchScore;
  final String summary;
  final List<String> matchedKeywords;
  final List<String> missingKeywords;
  final List<String> recommendations;

  factory MatchResult.fromJson(Map<String, dynamic> j) => MatchResult(
        matchScore: asInt(j['matchScore']).clamp(0, 100),
        summary: asString(j['summary']),
        matchedKeywords: asStringList(j['matchedKeywords']),
        missingKeywords: asStringList(j['missingKeywords']),
        recommendations: asStringList(j['recommendations']),
      );
}

class CoverLetterResult {
  const CoverLetterResult({
    required this.subject,
    required this.body,
    required this.placeholders,
    required this.unverifiedNumbers,
  });

  final String subject;
  final String body;
  final List<String> placeholders;
  final List<String> unverifiedNumbers;

  factory CoverLetterResult.fromJson(Map<String, dynamic> j) => CoverLetterResult(
        subject: asString(j['subject']),
        body: asString(j['body']),
        placeholders: asStringList(j['placeholders']),
        unverifiedNumbers: asStringList(j['unverifiedNumbers']),
      );
}

class LinkedInResult {
  const LinkedInResult({
    required this.headline,
    required this.about,
    required this.placeholders,
    required this.unverifiedNumbers,
  });

  final String headline;
  final String about;
  final List<String> placeholders;
  final List<String> unverifiedNumbers;

  factory LinkedInResult.fromJson(Map<String, dynamic> j) => LinkedInResult(
        headline: asString(j['headline']),
        about: asString(j['about']),
        placeholders: asStringList(j['placeholders']),
        unverifiedNumbers: asStringList(j['unverifiedNumbers']),
      );
}

class SkillHighlight {
  const SkillHighlight({required this.skill, required this.evidence});

  final String skill;
  final String evidence;

  factory SkillHighlight.fromJson(Map<String, dynamic> j) =>
      SkillHighlight(skill: asString(j['skill']), evidence: asString(j['evidence']));
}

class SkillToLearn {
  const SkillToLearn({required this.skill, required this.reason, required this.priority});

  final String skill;
  final String reason;
  final String priority; // high | medium | low

  factory SkillToLearn.fromJson(Map<String, dynamic> j) => SkillToLearn(
        skill: asString(j['skill']),
        reason: asString(j['reason']),
        priority: asString(j['priority']).isEmpty ? 'medium' : asString(j['priority']),
      );
}

class SkillsResult {
  const SkillsResult({required this.highlight, required this.learn});

  final List<SkillHighlight> highlight;
  final List<SkillToLearn> learn;

  factory SkillsResult.fromJson(Map<String, dynamic> j) => SkillsResult(
        highlight: asMapList(j['highlight']).map(SkillHighlight.fromJson).toList(),
        learn: asMapList(j['learn']).map(SkillToLearn.fromJson).toList(),
      );
}

class CareerPath {
  const CareerPath({
    required this.title,
    required this.fit,
    required this.whyFits,
    required this.gaps,
    required this.nextSteps,
  });

  final String title;
  final int fit;
  final String whyFits;
  final List<String> gaps;
  final List<String> nextSteps;

  factory CareerPath.fromJson(Map<String, dynamic> j) => CareerPath(
        title: asString(j['title']),
        fit: asInt(j['fit']).clamp(0, 100),
        whyFits: asString(j['whyFits']),
        gaps: asStringList(j['gaps']),
        nextSteps: asStringList(j['nextSteps']),
      );
}

class CareerPathsResult {
  const CareerPathsResult({required this.paths});

  final List<CareerPath> paths;

  factory CareerPathsResult.fromJson(Map<String, dynamic> j) =>
      CareerPathsResult(paths: asMapList(j['paths']).map(CareerPath.fromJson).toList());
}

class ChatMessage {
  const ChatMessage({required this.role, required this.text});

  /// 'user' or 'assistant'
  final String role;
  final String text;

  bool get isUser => role == 'user';

  Map<String, String> toJson() => {'role': role, 'text': text};
}

class ParsedResume {
  const ParsedResume({required this.content});

  final ResumeContent content;

  factory ParsedResume.fromJson(Map<String, dynamic> j) => ParsedResume(
        content: ResumeContent.fromJson(Map<String, dynamic>.from((j['content'] as Map?) ?? {})),
      );
}
