import 'models.dart';

const int _maxChars = 42;

/// Splits a long subtitle into lines of about 42 characters. Timing is
/// shared between the lines in proportion to their length.
List<SubtitleSegment> splitLong(SubtitleSegment s) {
  if (s.text.length <= _maxChars) return [s];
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
