import 'models.dart';
import 'word_display.dart';

/// Treats Arabic yeh/kaf the same as the Persian letters.
String _norm(String s) => s
    .replaceAll('\u064A', '\u06CC')
    .replaceAll('\u0643', '\u06A9')
    .replaceAll('\u0649', '\u06CC');

int _countIn(String text, String nq) {
  final n = _norm(text);
  var count = 0;
  var i = n.indexOf(nq);
  while (i >= 0) {
    count++;
    i = n.indexOf(nq, i + nq.length);
  }
  return count;
}

int countMatches(List<SubtitleSegment> segs, String query) {
  final nq = _norm(query);
  if (nq.isEmpty) return 0;
  return segs.fold<int>(0, (a, s) => a + _countIn(s.text, nq));
}

/// Replaces every match in every subtitle and returns how many were replaced.
int replaceAllText(List<SubtitleSegment> segs, String query, String repl) {
  final nq = _norm(query);
  if (nq.isEmpty) return 0;
  var total = 0;
  for (final s in segs) {
    final n = _norm(s.text);
    var i = n.indexOf(nq);
    if (i < 0) continue;
    final b = StringBuffer();
    var from = 0;
    while (i >= 0) {
      total++;
      b.write(s.text.substring(from, i));
      b.write(repl);
      from = i + nq.length;
      i = n.indexOf(nq, from);
    }
    b.write(s.text.substring(from));
    _apply(s, b.toString().replaceAll(RegExp(r'\s{2,}'), ' ').trim());
  }
  segs.removeWhere((s) => s.text.isEmpty);
  return total;
}

void _apply(SubtitleSegment s, String text) {
  s.text = text;
  final parts = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (parts.length == s.words.length) {
    for (var i = 0; i < parts.length; i++) {
      s.words[i].text = parts[i];
    }
  } else {
    rebuildWords(s);
  }
}
