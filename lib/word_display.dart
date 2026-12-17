import 'models.dart';
import 'word_mode.dart';

/// Markers that [displayText] puts around the highlighted word.
const String kHlOpen = '\uE000';
const String kHlClose = '\uE001';

/// Spreads word timings evenly over the segment, in proportion to length.
void rebuildWords(SubtitleSegment s) {
  final parts = s.text
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  final total = parts.fold<int>(0, (a, w) => a + w.length);
  final ms = (s.end - s.start).inMilliseconds;
  final words = <WordTiming>[];
  var before = 0;
  for (final w in parts) {
    final from = total == 0 ? 0 : ms * before ~/ total;
    before += w.length;
    final to = total == 0 ? 0 : ms * before ~/ total;
    words.add(
      WordTiming(
        w,
        s.start + Duration(milliseconds: from),
        s.start + Duration(milliseconds: to),
      ),
    );
  }
  s.words = words;
}

/// The text to show for [s] at time [pos] in the given [mode].
String? displayText(SubtitleSegment? s, Duration pos, WordMode mode) {
  if (s == null) return null;
  if (mode == WordMode.full || s.words.isEmpty) return s.text;
  var last = -1;
  for (var i = 0; i < s.words.length; i++) {
    if (s.words[i].start <= pos) last = i;
  }
  if (mode == WordMode.highlight) return _highlighted(s.words, last);
  if (last < 0) return null;
  if (mode == WordMode.single) return s.words[last].text;
  return s.words.take(last + 1).map((w) => w.text).join(' ');
}

/// When the animation of the text shown at [pos] began.
Duration? animStart(SubtitleSegment? s, Duration pos, WordMode mode) {
  if (s == null) return null;
  if (mode == WordMode.single && s.words.isNotEmpty) {
    Duration? start;
    for (final w in s.words) {
      if (w.start <= pos) start = w.start;
    }
    return start;
  }
  return s.start;
}

String _highlighted(List<WordTiming> words, int current) {
  final parts = <String>[];
  for (var i = 0; i < words.length; i++) {
    final w = words[i].text;
    parts.add(i == current ? '$kHlOpen$w$kHlClose' : w);
  }
  return parts.join(' ');
}
