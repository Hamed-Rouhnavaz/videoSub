import 'models.dart';

const int _maxChars = 42;

/// Splits a long subtitle into lines of about 42 characters. Uses the word
/// timings when there are any, otherwise shares the time by text length.
List<SubtitleSegment> splitLong(SubtitleSegment s) {
  if (s.text.length <= _maxChars) return [s];
  if (s.words.isEmpty) return _splitByChars(s);

  final out = <SubtitleSegment>[];
  var line = <WordTiming>[];
  var len = 0;

  void flush() {
    if (line.isEmpty) return;
    final text = line.map((w) => w.text).join(' ');
    out.add(SubtitleSegment(line.first.start, line.last.end, text, line));
    line = <WordTiming>[];
    len = 0;
  }

  for (final w in s.words) {
    if (line.isNotEmpty && len + 1 + w.text.length > _maxChars) flush();
    len += (line.isEmpty ? 0 : 1) + w.text.length;
    line.add(w);
  }
  flush();
  return out;
}

List<SubtitleSegment> _splitByChars(SubtitleSegment s) {
  final lines = <String>[];
  var cur = '';
  for (final w in s.text.split(RegExp(r'\s+'))) {
    if (cur.isNotEmpty && cur.length + 1 + w.length > _maxChars) {
      lines.add(cur);
      cur = w;
    } else {
      cur = cur.isEmpty ? w : '$cur $w';
    }
  }
  if (cur.isNotEmpty) lines.add(cur);

  final total = lines.fold<int>(0, (a, l) => a + l.length);
  final ms = (s.end - s.start).inMilliseconds;
  final out = <SubtitleSegment>[];
  var before = 0;
  for (final l in lines) {
    final from = s.start + Duration(milliseconds: ms * before ~/ total);
    before += l.length;
    final to = s.start + Duration(milliseconds: ms * before ~/ total);
    out.add(SubtitleSegment(from, to, l));
  }
  return out;
}
