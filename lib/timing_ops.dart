import 'package:flutter/material.dart';

import 'models.dart';

/// Moves all subtitles by [ms]; nothing is pushed before zero.
void shiftSegments(List<SubtitleSegment> list, int ms) {
  if (list.isEmpty) return;
  var first = list.first.start.inMilliseconds;
  for (final s in list) {
    if (s.start.inMilliseconds < first) first = s.start.inMilliseconds;
  }
  final d = Duration(milliseconds: ms < -first ? -first : ms);
  for (final s in list) {
    s.start += d;
    s.end += d;
    for (final w in [...s.words, ...?s.originalWords]) {
      w.start += d;
      w.end += d;
    }
  }
}

/// Removes overlaps and lengthens very short subtitles.
/// Returns how many subtitles changed.
int fixTimings(List<SubtitleSegment> list) {
  const minLen = Duration(milliseconds: 600);
  const minGap = Duration(milliseconds: 300);
  list.sort((a, b) => a.start.compareTo(b.start));
  final before = [for (final s in list) (s.start, s.end)];
  for (var i = 0; i < list.length; i++) {
    final s = list[i];
    if (s.end < s.start + minLen) s.end = s.start + minLen;
    if (i + 1 >= list.length) continue;
    final next = list[i + 1];
    if (next.start < s.start + minGap) next.start = s.start + minGap;
    if (s.end > next.start) s.end = next.start;
  }
  var changed = 0;
  for (var i = 0; i < list.length; i++) {
    final s = list[i];
    if (before[i] == (s.start, s.end)) continue;
    changed++;
    for (final w in s.words) {
      if (w.start < s.start) w.start = s.start;
      if (w.start > s.end) w.start = s.end;
      if (w.end > s.end) w.end = s.end;
      if (w.end < w.start) w.end = w.start;
    }
  }
  return changed;
}

/// Asks how far to move; returns milliseconds (positive means later).
Future<int?> showShiftDialog(BuildContext context) {
  return showDialog<int>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('جابه‌جایی همه‌ی زمان‌ها'),
      children: [
        for (final ms in const [-1000, -500, -200, 200, 500, 1000])
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(ms),
            child: Text(
              '${ms.abs()} میلی‌ثانیه ${ms < 0 ? 'زودتر' : 'دیرتر'}',
            ),
          ),
      ],
    ),
  );
}
