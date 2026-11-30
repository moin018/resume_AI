import 'package:flutter_test/flutter_test.dart';
import 'package:resume_ai/features/resume/domain/resume_content.dart';

ResumeContent _sample() => const ResumeContent(
      fullName: 'Jane Doe',
      email: 'jane@example.com',
      summary: 'Developer who builds web apps.',
      experience: [
        ExperienceItem(
          company: 'Acme',
          title: 'Developer',
          start: '2019',
          end: '2022',
          bullets: ['Built dashboards with React.', 'Worked with 4 engineers.'],
        ),
      ],
      skills: ['React', 'SQL'],
    );

void main() {
  group('ResumeContent', () {
    test('JSON round trip keeps data', () {
      final copy = ResumeContent.fromJson(_sample().toJson());
      expect(copy.fullName, 'Jane Doe');
      expect(copy.experience.single.bullets.length, 2);
      expect(copy.skills, ['React', 'SQL']);
    });

    test('fromJson tolerates missing and wrong-typed fields', () {
      final c = ResumeContent.fromJson({'fullName': 42, 'skills': 'nope', 'experience': [1, 2]});
      expect(c.fullName, '');
      expect(c.skills, isEmpty);
      expect(c.experience, isEmpty);
    });

    test('toPlainText contains the main sections', () {
      final text = _sample().toPlainText();
      expect(text, contains('Jane Doe'));
      expect(text, contains('SUMMARY'));
      expect(text, contains('EXPERIENCE'));
      expect(text, contains('- Built dashboards with React.'));
      expect(text, contains('SKILLS'));
    });

    test('empty content is blank', () {
      expect(ResumeContent.empty.isBlank, isTrue);
      expect(_sample().isBlank, isFalse);
    });

    test('replaceText swaps a bullet and leaves the rest untouched', () {
      final next = _sample().replaceText('Built dashboards with React.', 'Built React dashboards.');
      expect(next, isNotNull);
      expect(next!.experience.single.bullets.first, 'Built React dashboards.');
      expect(next.experience.single.bullets.last, 'Worked with 4 engineers.');
    });

    test('replaceText accepts a leading dash from the plain-text view', () {
      final next = _sample().replaceText('- Worked with 4 engineers.', 'Collaborated with 4 engineers.');
      expect(next!.experience.single.bullets.last, 'Collaborated with 4 engineers.');
    });

    test('replaceText returns null when the text is not found', () {
      expect(_sample().replaceText('Led a team of 50', 'x'), isNull);
      expect(_sample().replaceText('   ', 'x'), isNull);
    });
  });
}
