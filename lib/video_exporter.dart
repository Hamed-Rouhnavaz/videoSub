import 'dart:async';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';

import 'audio_filters.dart';
import 'models.dart';

class _Attempt {
  const _Attempt(
    this.label,
    this.video,
    this.stall,
    this.denoise,
    this.hardware,
  );

  final String label;
  final String video;
  final int stall;
  final bool denoise;
  final bool hardware;
}

/// Burns the overlay frames into the video with FFmpeg. Returns true when the
/// hardware encoder was used. Falls back to the software encoder (and finally
/// to no noise removal) when an attempt fails or stops answering.
Future<bool> burnOverlay({
  required String videoPath,
  required String listPath,
  required String outPath,
  required int width,
  required int height,
  required bool pad,
  required int totalMs,
  required int startMs,
  required bool denoise,
  required int bitrate,
  required int mpegQ,
  required bool tryHardware,
  required bool Function() isCancelled,
  required void Function(double) onProgress,
  required void Function(String) onInfo,
}) async {
  final fit = pad
      ? 'scale=$width:$height:force_original_aspect_ratio=decrease,'
            'pad=$width:$height:(ow-iw)/2:(oh-ih)/2'
      : 'scale=$width:$height:force_original_aspect_ratio=increase,'
            'crop=$width:$height';
  final filter =
      '[0:v]$fit,setsar=1[b];'
      '[b][1:v]overlay=0:0:eof_action=pass[v]';
  final hw = '-c:v h264_mediacodec -b:v $bitrate -g 60 -pix_fmt nv12';
  final sw = '-c:v mpeg4 -q:v $mpegQ -pix_fmt yuv420p';
  final attempts = <_Attempt>[
    if (tryHardware) _Attempt('سخت‌افزاری', hw, 40, denoise, true),
    _Attempt('نرم‌افزاری', sw, 120, denoise, false),
    if (denoise) _Attempt('نرم‌افزاری بدون حذف نویز', sw, 120, false, false),
  ];

  var lastTail = '';
  for (final a in attempts) {
    final audio = a.denoise ? '-af "$kDenoiseFilter" ' : '';
    final cmd =
        '-y -ss ${startMs / 1000} -t ${totalMs / 1000} '
        '-i "$videoPath" -f concat -safe 0 -i "$listPath" '
        '-filter_complex "$filter" -map "[v]" -map 0:a? ${a.video} '
        '$audio-c:a aac -b:a 128k -movflags +faststart "$outPath"';
    final done = Completer<bool>();
    final tail = <String>[];
    var lastTick = DateTime.now();
    var stalled = false;
    onInfo('انکودر ${a.label}: در حال شروع...');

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
        onInfo(
          'انکودر ${a.label}\n'
          'فریم ${stats.getVideoFrameNumber()} | سرعت $speed برابر',
        );
      },
    );

    final watchdog = Timer.periodic(const Duration(seconds: 5), (_) {
      final idle = DateTime.now().difference(lastTick).inSeconds;
      if (idle > a.stall && !stalled && !done.isCompleted) {
        stalled = true;
        onInfo('انکودر ${a.label} پاسخ نمی‌دهد؛ مورد بعدی امتحان می‌شود...');
        FFmpegKit.cancel();
        Future<void>.delayed(const Duration(seconds: 5), () {
          if (!done.isCompleted) done.complete(false);
        });
      }
    });
    final ok = await done.future;
    watchdog.cancel();
    if (ok) return a.hardware;
    lastTail = tail.join('\n');
    if (isCancelled()) throw const EngineException('لغو شد.');
  }
  throw EngineException('ساخت ویدیو ناموفق بود.\n$lastTail');
}
