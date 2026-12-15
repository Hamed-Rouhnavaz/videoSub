import 'dart:async';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';

import 'models.dart';

class _Encoder {
  const _Encoder(this.label, this.args, this.stallSeconds);

  final String label;
  final String args;
  final int stallSeconds;
}

/// Burns the overlay frames into the video with FFmpeg. Tries the phone's
/// hardware H.264 encoder first; if it fails or stops answering, falls back
/// to the software MPEG-4 encoder.
Future<bool> burnOverlay({
  required String videoPath,
  required String listPath,
  required String outPath,
  required int width,
  required int height,
  required int totalMs,
  required int startMs,
  required int bitrate,
  required int mpegQ,
  required bool tryHardware,
  required bool Function() isCancelled,
  required void Function(double) onProgress,
  required void Function(String) onInfo,
}) async {
  final filter = '[0:v]scale=$width:$height[b];'
      '[b][1:v]overlay=0:0:eof_action=pass[v]';
  final encoders = [
    _Encoder(
      'سخت‌افزاری',
      '-c:v h264_mediacodec -b:v $bitrate -g 60 -pix_fmt nv12',
      40,
    ),
    _Encoder('نرم‌افزاری', '-c:v mpeg4 -q:v $mpegQ -pix_fmt yuv420p', 120),
  ];

  var lastTail = '';
  for (final enc in encoders.skip(tryHardware ? 0 : 1)) {
    final cmd = '-y -ss ${startMs / 1000} -t ${totalMs / 1000} -i "$videoPath" -f concat -safe 0 -i "$listPath" '
        '-filter_complex "$filter" -map "[v]" -map 0:a? ${enc.args} '
        '-c:a aac -b:a 128k -movflags +faststart "$outPath"';
    final done = Completer<bool>();
    final tail = <String>[];
    var lastTick = DateTime.now();
    var stalled = false;
    onInfo('انکودر ${enc.label}: در حال شروع...');

    FFmpegKit.executeAsync(
      cmd,
      (session) async {
        final code = await session.getReturnCode();
        if (!done.isCompleted) done.complete(ReturnCode.isSuccess(code));
      },
      (log) {
        tail.add(log.getMessage());
        if (tail.length > 6) tail.removeAt(0);
      },
      (stats) {
        lastTick = DateTime.now();
        final t = stats.getTime();
        if (totalMs > 0 && t > 0) {
          onProgress((t / totalMs).clamp(0.0, 1.0).toDouble());
        }
        final speed = stats.getSpeed().toStringAsFixed(2);
        onInfo('انکودر ${enc.label}\n'
            'فریم ${stats.getVideoFrameNumber()} | سرعت $speed برابر');
      },
    );

    final watchdog = Timer.periodic(const Duration(seconds: 5), (_) {
      final idle = DateTime.now().difference(lastTick).inSeconds;
      if (idle > enc.stallSeconds && !stalled && !done.isCompleted) {
        stalled = true;
        onInfo('انکودر ${enc.label} پاسخ نمی‌دهد؛ انکودر بعدی امتحان می‌شود...');
        FFmpegKit.cancel();
        Future<void>.delayed(const Duration(seconds: 5), () {
          if (!done.isCompleted) done.complete(false);
        });
      }
    });
    final ok = await done.future;
    watchdog.cancel();
    if (ok) return enc == encoders.first;
    lastTail = tail.join('\n');
    if (isCancelled()) throw const EngineException('لغو شد.');
  }
  throw EngineException('ساخت ویدیو ناموفق بود.\n$lastTail');
}
