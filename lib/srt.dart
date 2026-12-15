import 'dart:math' as math;

import 'models.dart';

String srtTime(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final ms = (d.inMilliseconds % 1000).toString().padLeft(3, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)},$ms';
}

/// Builds an SRT file. Only the part between [startMs] and [endMs] is kept
/// and times are shifted so the first kept moment is zero.
String buildSrt(List<SubtitleSegment> segments, {int startMs = 0, int? endMs}) {
  final end = endMs ?? (1 << 40);
  final items = <(Duration, Duration, String)>[];
  for (final s in segments) {
    final a = s.start.inMilliseconds;
    final b = s.end.inMilliseconds;
    if (b <= startMs || a >= end) continue;
    items.add((
      Duration(milliseconds: math.max(a, startMs) - startMs),
      Duration(milliseconds: math.min(b, end) - startMs),
      s.text,
    ));
  }
  items.sort((x, y) => x.$1.compareTo(y.$1));

  final out = StringBuffer();
  for (var i = 0; i < items.length; i++) {
    out.writeln(i + 1);
    out.writeln('${srtTime(items[i].$1)} --> ${srtTime(items[i].$2)}');
    out.writeln(items[i].$3);
    out.writeln();
  }
  return out.toString();
}
