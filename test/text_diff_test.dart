import 'package:flutter_test/flutter_test.dart';
import 'package:resume_ai/features/resume/domain/text_diff.dart';

void main() {
  group('TextDiff', () {
    test('marks removed and added lines and keeps unchanged ones', () {
      final diff = TextDiff.compare('a\nb\nc', 'a\nc\nd');
      expect(diff.lines.map((l) => l.type).toList(), [
        DiffType.same,
        DiffType.removed,
        DiffType.same,
        DiffType.added,
      ]);
      expect(diff.added, 1);
      expect(diff.removed, 1);
      expect(diff.hasChanges, isTrue);
    });

    test('identical text has no changes', () {
      final diff = TextDiff.compare('x\ny', 'x\ny');
      expect(diff.hasChanges, isFalse);
    });

    test('ignores blank lines and trailing spaces', () {
      final diff = TextDiff.compare('x  \n\ny', 'x\ny');
      expect(diff.hasChanges, isFalse);
    });

    test('handles empty inputs', () {
      expect(TextDiff.compare('', 'new').added, 1);
      expect(TextDiff.compare('old', '').removed, 1);
      expect(TextDiff.compare('', '').lines, isEmpty);
    });
  });
}
