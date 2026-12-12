import 'dart:math' as math;
import 'dart:typed_data';

const int frameSamples = 320;
const int frameMs = 20;
const int framesPerSecond = 50;

Float64List frameRms(ByteData pcm, int frames) {
  final rms = Float64List(frames);
  for (var f = 0; f < frames; f++) {
    var sum = 0.0;
    final base = f * frameSamples * 2;
    for (var i = 0; i < frameSamples; i++) {
      final s = pcm.getInt16(base + i * 2, Endian.little);
      sum += s * s;
    }
    rms[f] = math.sqrt(sum / frameSamples);
  }
  return rms;
}

List<bool> silenceMask(Float64List rms) {
  final sorted = Float64List.fromList(rms)..sort();
  final floor = sorted[(rms.length * 0.1).floor()];
  final threshold = math.max(floor * 3, 200.0);
  return List<bool>.generate(rms.length, (f) => rms[f] < threshold);
}

List<(int, int)> silenceRuns(List<bool> silent, int minFrames) {
  final runs = <(int, int)>[];
  var f = 0;
  while (f < silent.length) {
    if (!silent[f]) {
      f++;
      continue;
    }
    var e = f;
    while (e < silent.length && silent[e]) {
      e++;
    }
    if (e - f >= minFrames) runs.add((f, e));
    f = e;
  }
  return runs;
}
