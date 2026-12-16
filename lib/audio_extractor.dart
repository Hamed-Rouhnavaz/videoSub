import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';
import 'package:path_provider/path_provider.dart';

import 'audio_filters.dart';
import 'models.dart';

class ExtractedAudio {
  const ExtractedAudio(this.path, this.seconds);

  final String path;
  final double seconds;
}

/// Extracts mono 16 kHz PCM16 WAV audio from a video file. With [denoise]
/// the noise filter is tried first; if FFmpeg rejects it, it runs without.
Future<ExtractedAudio> extractAudio(
  String videoPath, {
  bool denoise = false,
}) async {
  final dir = await getTemporaryDirectory();
  final out = '${dir.path}/audio_test.wav';
  final base = '-y -i "$videoPath" -vn -ac 1 -ar 16000';
  final tail = '-c:a pcm_s16le "$out"';

  var session = await FFmpegKit.execute(
    denoise ? '$base -af "$kDenoiseFilter" $tail' : '$base $tail',
  );
  var code = await session.getReturnCode();
  if (denoise && !ReturnCode.isSuccess(code)) {
    session = await FFmpegKit.execute('$base $tail');
    code = await session.getReturnCode();
  }
  if (!ReturnCode.isSuccess(code)) {
    final output = await session.getOutput();
    throw EngineException('خطا در FFmpeg (کد: $code)\n${output ?? ''}');
  }
  final size = await File(out).length();
  return ExtractedAudio(out, (size - 44) / 32000);
}
