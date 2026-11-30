import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';

import '../../../core/errors/error_mapper.dart';
import '../domain/ai_models.dart';
import '../domain/ai_repository.dart';

/// Calls the `aiTask` Cloud Function. No AI keys exist in this app: the server
/// holds them, validates the output and runs the anti-fabrication guards.
class CallableAiRepository implements AiRepository {
  CallableAiRepository(this._functions);

  final FirebaseFunctions _functions;

  Future<AiResponse<T>> _call<T>(
    String task,
    Map<String, dynamic> input,
    T Function(Map<String, dynamic> data) parse,
  ) async {
    try {
      final callable = _functions.httpsCallable(
        'aiTask',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 70)),
      );
      final res = await callable.call<dynamic>({'task': task, 'input': input});

      // Convert the platform map into a plain, deeply typed JSON map.
      final body = jsonDecode(jsonEncode(res.data)) as Map<String, dynamic>;
      final data = Map<String, dynamic>.from(body['data'] as Map);
      final meta = Map<String, dynamic>.from((body['meta'] as Map?) ?? {});
      return AiResponse(data: parse(data), mock: meta['mock'] == true);
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<AiResponse<AnalysisResult>> analyzeResume({
    required String resumeText,
    String targetRole = '',
  }) =>
      _call('analyze_resume', {'resumeText': resumeText, 'targetRole': targetRole}, AnalysisResult.fromJson);

  @override
  Future<AiResponse<ImproveResult>> improveResume({
    required String resumeText,
    String targetRole = '',
    String extraFacts = '',
  }) =>
      _call(
        'improve_resume',
        {'resumeText': resumeText, 'targetRole': targetRole, 'notes': extraFacts},
        ImproveResult.fromJson,
      );

  @override
  Future<AiResponse<MatchResult>> matchJob({
    required String resumeText,
    required String jobDescription,
  }) =>
      _call(
        'match_job',
        {'resumeText': resumeText, 'jobDescription': jobDescription},
        MatchResult.fromJson,
      );

  @override
  Future<AiResponse<CoverLetterResult>> generateCoverLetter({
    required String resumeText,
    required String jobDescription,
    required String tone,
    String extraFacts = '',
  }) =>
      _call(
        'cover_letter',
        {
          'resumeText': resumeText,
          'jobDescription': jobDescription,
          'tone': tone,
          'notes': extraFacts,
        },
        CoverLetterResult.fromJson,
      );

  @override
  Future<AiResponse<LinkedInResult>> generateLinkedIn({
    required String resumeText,
    String targetRole = '',
    required String tone,
  }) =>
      _call(
        'linkedin_summary',
        {'resumeText': resumeText, 'targetRole': targetRole, 'tone': tone},
        LinkedInResult.fromJson,
      );

  @override
  Future<AiResponse<SkillsResult>> recommendSkills({
    required String resumeText,
    String targetRole = '',
  }) =>
      _call(
        'skills_recommend',
        {'resumeText': resumeText, 'targetRole': targetRole},
        SkillsResult.fromJson,
      );

  @override
  Future<AiResponse<CareerPathsResult>> suggestCareerPaths({
    required String resumeText,
    String interests = '',
  }) =>
      _call(
        'career_paths',
        {'resumeText': resumeText, 'notes': interests},
        CareerPathsResult.fromJson,
      );

  @override
  Future<AiResponse<String>> chat({
    required List<ChatMessage> messages,
    String resumeText = '',
  }) =>
      _call(
        'chat',
        {'messages': messages.map((m) => m.toJson()).toList(), 'resumeText': resumeText},
        (d) => (d['reply'] as String?) ?? '',
      );

  @override
  Future<AiResponse<ParsedResume>> parseResume(String extractedText) =>
      _call('parse_resume', {'resumeText': extractedText}, ParsedResume.fromJson);
}
