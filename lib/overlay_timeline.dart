import 'models.dart';
import 'sticker_item.dart';
import 'subtitle_style.dart';
import 'word_display.dart';
import 'word_mode.dart';

/// What is on screen during [startMs, startMs + durationMs) of the output.
class OverlaySlice {
  const OverlaySlice(this.startMs, this.durationMs, this.text, this.stickers);

  final int startMs;
  final int durationMs;
  final String? text;
  final List<StickerItem> stickers;

  bool get isBlank => (text ?? '').isEmpty && stickers.isEmpty;

  String get key =>
      '${text ?? ''}|${stickers.map((s) => identityHashCode(s)).join(',')}';
}

/// Builds the overlay timeline for the video range [startMs, endMs). Times
/// in the result start at zero, like the trimmed output video.
List<OverlaySlice> buildTimeline({
  required List<SubtitleSegment> segments,
  required List<StickerItem> stickers,
  required SubtitleStyle style,
  required int startMs,
  required int endMs,
}) {
  final points = <int>{startMs, endMs};
  void add(Duration d) {
    final ms = d.inMilliseconds;
    if (ms > startMs && ms < endMs) points.add(ms);
  }

  for (final s in segments) {
    add(s.start);
    add(s.end);
    if (style.wordMode != WordMode.full) {
      for (final w in s.words) {
        add(w.start);
      }
    }
  }
  for (final k in stickers) {
    add(k.start);
    add(k.end);
  }

  final times = points.toList()..sort();
  final out = <OverlaySlice>[];
  for (var i = 0; i < times.length - 1; i++) {
    final t = Duration(milliseconds: times[i]);
    final idx = segments.indexWhere((s) => t >= s.start && t < s.end);
    final seg = idx >= 0 ? segments[idx] : null;
    final next = OverlaySlice(
      times[i] - startMs,
      times[i + 1] - times[i],
      displayText(seg, t, style.wordMode),
      stickers.where((k) => k.visibleAt(t)).toList(),
    );
    if (out.isNotEmpty && out.last.key == next.key) {
      final p = out.removeLast();
      out.add(OverlaySlice(
        p.startMs,
        p.durationMs + next.durationMs,
        p.text,
        p.stickers,
      ));
    } else {
      out.add(next);
    }
  }
  return out;
}
