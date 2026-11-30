enum DiffType { same, added, removed }

class DiffLine {
  const DiffLine(this.type, this.text);

  final DiffType type;
  final String text;
}

class DiffResult {
  const DiffResult(this.lines);

  final List<DiffLine> lines;

  int get added => lines.where((l) => l.type == DiffType.added).length;
  int get removed => lines.where((l) => l.type == DiffType.removed).length;
  bool get hasChanges => added > 0 || removed > 0;
}

/// Line-by-line diff using the longest-common-subsequence algorithm.
/// Used to compare two resume versions.
class TextDiff {
  TextDiff._();

  static DiffResult compare(String before, String after) {
    final a = _lines(before);
    final b = _lines(after);

    // lcs[i][j] = length of the LCS of a[i..] and b[j..]
    final lcs = List.generate(a.length + 1, (_) => List<int>.filled(b.length + 1, 0));
    for (var i = a.length - 1; i >= 0; i--) {
      for (var j = b.length - 1; j >= 0; j--) {
        lcs[i][j] = a[i] == b[j]
            ? lcs[i + 1][j + 1] + 1
            : (lcs[i + 1][j] >= lcs[i][j + 1] ? lcs[i + 1][j] : lcs[i][j + 1]);
      }
    }

    final out = <DiffLine>[];
    var i = 0;
    var j = 0;
    while (i < a.length && j < b.length) {
      if (a[i] == b[j]) {
        out.add(DiffLine(DiffType.same, a[i]));
        i++;
        j++;
      } else if (lcs[i + 1][j] >= lcs[i][j + 1]) {
        out.add(DiffLine(DiffType.removed, a[i]));
        i++;
      } else {
        out.add(DiffLine(DiffType.added, b[j]));
        j++;
      }
    }
    while (i < a.length) {
      out.add(DiffLine(DiffType.removed, a[i++]));
    }
    while (j < b.length) {
      out.add(DiffLine(DiffType.added, b[j++]));
    }
    return DiffResult(out);
  }

  static List<String> _lines(String text) =>
      text.split('\n').map((l) => l.trimRight()).where((l) => l.trim().isNotEmpty).toList();
}
