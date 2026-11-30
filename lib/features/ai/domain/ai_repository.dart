import 'ai_models.dart';

/// Everything the AI backend can do. Implementations talk to our secure server only.
/// `resumeText` is always the plain-text version of a resume the user owns.
abstract class AiRepository {
  Future<AiResponse<AnalysisResult>> analyzeResume({required String resumeText, String targetRole = ''});

  Future<AiResponse<ImproveResult>> improveResume({
    required String resumeText,
    String targetRole = '',
    String extraFacts = '',
  });

  Future<AiResponse<MatchResult>> matchJob({
    required String resumeText,
    required String jobDescription,
  });

  Future<AiResponse<CoverLetterResult>> generateCoverLetter({
    required String resumeText,
    required String jobDescription,
    required String tone,
    String extraFacts = '',
  });

  Future<AiResponse<LinkedInResult>> generateLinkedIn({
    required String resumeText,
    String targetRole = '',
    required String tone,
  });

  Future<AiResponse<SkillsResult>> recommendSkills({
    required String resumeText,
    String targetRole = '',
  });

  Future<AiResponse<CareerPathsResult>> suggestCareerPaths({
    required String resumeText,
    String interests = '',
  });

  Future<AiResponse<String>> chat({
    required List<ChatMessage> messages,
    String resumeText = '',
  });

  Future<AiResponse<ParsedResume>> parseResume(String extractedText);
}
