import 'frame_analysis.dart';

int? _pickCut(List<(int, int)> runs, int start, int minOff, int maxOff) {
  int? best;
  var bestLen = 0;
  for (final r in runs) {
    final mid = (r.$1 + r.$2) ~/ 2;
    if (mid <= start + minOff || mid > start + maxOff) continue;
    if (r.$2 - r.$1 > bestLen) {
      bestLen = r.$2 - r.$1;
      best = mid;
    }
  }
  return best;
}

/// Cuts [0, frames) into pieces of at most 25 seconds, preferably in silences.
List<(int, int)> planBounds(int frames, List<(int, int)> runs) {
  const maxFrames = 25 * framesPerSecond;
  const preferMin = 10 * framesPerSecond;
  const hardMin = 4 * framesPerSecond;
  final bounds = <(int, int)>[];
  var start = 0;
  while (start < frames) {
    var end = frames;
    if (frames - start > maxFrames) {
      end = _pickCut(runs, start, preferMin, maxFrames) ??
          _pickCut(runs, start, hardMin, maxFrames) ??
          start + maxFrames;
    }
    bounds.add((start, end));
    start = end;
  }
  return bounds;
}
