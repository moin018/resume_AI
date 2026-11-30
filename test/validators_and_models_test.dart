import 'package:flutter_test/flutter_test.dart';
import 'package:resume_ai/core/utils/validators.dart';
import 'package:resume_ai/features/ai/domain/ai_models.dart';
import 'package:resume_ai/features/resume/domain/resume_template.dart';

void main() {
  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('nope'), isNotNull);
      expect(Validators.email('a@b.co'), isNull);
      expect(Validators.optionalEmail(''), isNull);
      expect(Validators.optionalEmail('bad'), isNotNull);
    });

    test('password needs 8+ characters', () {
      expect(Validators.password('short'), isNotNull);
      expect(Validators.password('longenough'), isNull);
    });

    test('minLength trims before counting', () {
      final v = Validators.minLength(5, label: 'Text');
      expect(v('   ab   '), isNotNull);
      expect(v('abcde'), isNull);
    });
  });

  group('AI models', () {
    test('AnalysisResult clamps the score and tolerates missing fields', () {
      final r = AnalysisResult.fromJson({'score': 150, 'summary': 'ok'});
      expect(r.score, 100);
      expect(r.strengths, isEmpty);
      expect(r.sections, isEmpty);
    });

    test('Improvement exposes unverified numbers', () {
      final i = Improvement.fromJson({
        'section': 'Experience',
        'original': 'a',
        'improved': 'b 40%',
        'unverifiedNumbers': ['40%'],
      });
      expect(i.needsVerification, isTrue);
    });

    test('SkillToLearn defaults priority to medium', () {
      expect(SkillToLearn.fromJson({'skill': 'Go'}).priority, 'medium');
    });
  });

  group('Templates', () {
    test('byId falls back to classic', () {
      expect(ResumeTemplate.byId('modern').id, 'modern');
      expect(ResumeTemplate.byId('missing').id, 'classic');
      expect(ResumeTemplate.all.length, 3);
    });
  });
}
