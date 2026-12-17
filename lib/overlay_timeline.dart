import 'models.dart';
import 'sticker_item.dart';
import 'subtitle_anim.dart';
import 'subtitle_style.dart';
import 'word_display.dart';
import 'word_mode.dart';

/// What is on screen during [startMs, startMs + durationMs) of the output.
class OverlaySlice {
  const OverlaySlice(
    this.startMs,
    this.durationMs,
    this.text,
    this.stickers,
    this.style,
    this.anim,
  );

  final int startMs;
  final int durationMs;
  final String? text;
  final List<StickerItem> stickers;
  final SubtitleStyle style;
  final double anim;

  bool get isBlank => (text ?? '').isEmpty && stickers.isEmpty;

  String get key {
    final ids = stickers.map((s) => identityHashCode(s)).join(',');
    final look = (text ?? '').isEmpty ? '' : '${style.signature}|$anim';
    return '${text ?? ''}|$ids|$look';
  }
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
  void add(int ms) {
    if (ms > startMs && ms < endMs) points.add(ms);
  }

  void addAnim(int from) {
    for (var k = 1; k <= kAnimSteps.length; k++) {
      add(from + k * kAnimStepMs);
    }
  }

  for (final s in segments) {
    final eff = s.style ?? style;
    add(s.start.inMilliseconds);
    add(s.end.inMilliseconds);
    if (eff.wordMode != WordMode.full) {
      for (final w in s.words) {
        add(w.start.inMilliseconds);
      }
    }
    if (eff.anim != SubtitleAnim.none) {
      if (eff.wordMode == WordMode.single && s.words.isNotEmpty) {
        for (final w in s.words) {
          addAnim(w.start.inMilliseconds);
        }
      } else {
        addAnim(s.start.inMilliseconds);
      }
    }
  }
  for (final k in stickers) {
    add(k.start.inMilliseconds);
    add(k.end.inMilliseconds);
  }

  final times = points.toList()..sort();
  final out = <OverlaySlice>[];
  for (var i = 0; i < times.length - 1; i++) {
    final t = Duration(milliseconds: times[i]);
    final idx = segments.indexWhere((s) => t >= s.start && t < s.end);
    final seg = idx >= 0 ? segments[idx] : null;
    final eff = seg?.style ?? style;

    var anim = 1.0;
    if (eff.anim != SubtitleAnim.none) {
      final a0 = animStart(seg, t, eff.wordMode);
      if (a0 != null) {
        final el = (t - a0).inMilliseconds;
        if (el >= 0 && el < kAnimStepMs * kAnimSteps.length) {
          anim = kAnimSteps[el ~/ kAnimStepMs];
        }
      }
    }

    final next = OverlaySlice(
      times[i] - startMs,
      times[i + 1] - times[i],
      displayText(seg, t, eff.wordMode),
      stickers.where((k) => k.visibleAt(t)).toList(),
      eff,
      anim,
    );
    if (out.isNotEmpty && out.last.key == next.key) {
      final p = out.removeLast();
      out.add(
        OverlaySlice(
          p.startMs,
          p.durationMs + next.durationMs,
          p.text,
          p.stickers,
          p.style,
          p.anim,
        ),
      );
    } else {
      out.add(next);
    }
  }
  return out;
}
