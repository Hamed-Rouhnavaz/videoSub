import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'chunk_planner.dart';
import 'frame_analysis.dart';
import 'wav_utils.dart';

class AudioChunk {
  const AudioChunk(this.index, this.startMs, this.endMs, this.path);

  final int index;
  final int startMs;
  final int endMs;
  final String path;

  Duration get start => Duration(milliseconds: startMs);
}

class ChunkPlan {
  const ChunkPlan(this.chunks, this.skipped);

  final List<AudioChunk> chunks;
  final int skipped;
}

/// Splits a 16 kHz mono WAV at silences into chunks of at most 25 seconds.
Future<ChunkPlan> splitAudio(String wavPath, String outDir, int maxSeconds) {
  return Isolate.run(() => _splitSync(wavPath, outDir, maxSeconds));
}

ChunkPlan _splitSync(String wavPath, String outDir, int maxSeconds) {
  final bytes = File(wavPath).readAsBytesSync();
  final (offset, length) = findWavData(bytes);
  final frames = (length ~/ 2) ~/ frameSamples;
  if (frames == 0) return const ChunkPlan([], 0);

  final view = ByteData.sublistView(
    bytes,
    offset,
    offset + frames * frameSamples * 2,
  );
  final silent = silenceMask(frameRms(view, frames));
  final bounds = planBounds(frames, silenceRuns(silent, 15), maxSeconds);

  final dir = Directory(outDir);
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  dir.createSync(recursive: true);

  final chunks = <AudioChunk>[];
  var skipped = 0;
  for (final (s, e) in bounds) {
    var voiced = 0;
    for (var i = s; i < e; i++) {
      if (!silent[i]) voiced++;
    }
    if (voiced < 10) {
      skipped++;
      continue;
    }
    final pcm = Uint8List.sublistView(
      bytes,
      offset + s * frameSamples * 2,
      offset + e * frameSamples * 2,
    );
    final name = chunks.length.toString().padLeft(4, '0');
    final path = '$outDir/chunk_$name.wav';
    File(path).writeAsBytesSync(buildWavFile(pcm));
    chunks.add(AudioChunk(chunks.length, s * frameMs, e * frameMs, path));
  }
  return ChunkPlan(chunks, skipped);
}
