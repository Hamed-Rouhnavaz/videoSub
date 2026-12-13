import 'dart:async';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';

import 'models.dart';

/// Burns the overlay frames into the video with FFmpeg. Tries the phone's
/// hardware H.264 encoder first and falls back to MPEG-4.
Future<void> burnOverlay({
  required String videoPath,
  required String listPath,
  required String outPath,
  required int width,
  required int height,
  required int totalMs,
  required int bitrate,
  required void Function(double) onProgress,
}) async {
  final filter = '[0:v]scale=$width:$height[b];'
      '[b][1:v]overlay=0:0:format=auto:eof_action=pass,format=yuv420p[v]';
  final encoders = [
    '-c:v h264_mediacodec -b:v $bitrate',
    '-c:v mpeg4 -q:v 3',
  ];
  var lastLog = '';
  for (final enc in encoders) {
    final cmd = '-y -i "$videoPath" -f concat -safe 0 -i "$listPath" '
        '-filter_complex "$filter" -map "[v]" -map 0:a? $enc '
        '-c:a aac -b:a 128k -movflags +faststart "$outPath"';
    final done = Completer<bool>();
    FFmpegKit.executeAsync(
      cmd,
      (session) async {
        final code = await session.getReturnCode();
        final ok = ReturnCode.isSuccess(code);
        if (!ok) lastLog = await session.getOutput() ?? '';
        done.complete(ok);
      },
      null,
      (stats) {
        final t = stats.getTime();
        if (totalMs > 0 && t > 0) {
          onProgress((t / totalMs).clamp(0.0, 1.0).toDouble());
        }
      },
    );
    if (await done.future) return;
  }
  final tail =
      lastLog.length > 600 ? lastLog.substring(lastLog.length - 600) : lastLog;
  throw EngineException('ساخت ویدیو ناموفق بود.\n$tail');
}
