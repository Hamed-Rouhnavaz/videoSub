import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background_keeper.dart';
import 'error_log.dart';
import 'export_quality.dart';
import 'frame_presets.dart';
import 'models.dart';
import 'overlay_renderer.dart';
import 'overlay_timeline.dart';
import 'sticker_item.dart';
import 'subtitle_style.dart';
import 'video_exporter.dart';

class ExportJob extends ChangeNotifier {
  double progress = 0;
  String status = 'در حال آماده‌سازی...';
  String info = '';
  String? outPath;
  bool running = true;
  bool cancelled = false;

  int _lastPct = -1;

  void _set(String text, double p) {
    status = text;
    progress = p;
    final pct = (p * 100).round();
    if (pct != _lastPct) {
      _lastPct = pct;
      BackgroundKeeper.update('$text $pct٪');
    }
    notifyListeners();
  }

  void cancel() {
    cancelled = true;
    FFmpegKit.cancel();
    notifyListeners();
  }

  Future<void> run({
    required String videoPath,
    required List<SubtitleSegment> segments,
    required List<StickerItem> stickers,
    required SubtitleStyle style,
    required Size size,
    required int startMs,
    required int endMs,
    required ExportQuality quality,
    required bool denoise,
  }) async {
    final totalMs = endMs - startMs;
    await BackgroundKeeper.start('در حال آماده‌سازی...');
    try {
      if (totalMs <= 0) {
        throw const EngineException('بازه‌ی برش معتبر نیست.');
      }
      final ratio = videoFrame.value;
      final pad = videoPad.value;
      var cw = size.width;
      var ch = size.height;
      if (ratio != null) {
        // Crop shrinks the longer side; padding grows the shorter one.
        if ((size.width / size.height > ratio) != pad) {
          cw = size.height * ratio;
        } else {
          ch = size.width / ratio;
        }
      }
      final f = math.min(1.0, quality.maxSide / math.max(cw, ch));
      final ow = (cw * f / 2).round() * 2;
      final oh = (ch * f / 2).round() * 2;
      final tmp = await getTemporaryDirectory();
      final dir = '${tmp.path}/overlay';
      final out = '${tmp.path}/videosub_export.mp4';

      const layers = 'در حال ساخت لایه‌های زیرنویس و استیکر...';
      const video = 'در حال ساخت ویدیو...';
      _set(layers, 0);
      final states = buildTimeline(
        segments: segments,
        stickers: stickers,
        style: style,
        startMs: startMs,
        endMs: endMs,
      );
      final plan = await renderOverlays(
        states: states,
        style: style,
        size: Size(ow.toDouble(), oh.toDouble()),
        dir: dir,
        onProgress: (v) {
          if (cancelled) throw const EngineException('لغو شد.');
          _set(layers, v * 0.4);
        },
      );

      _set(video, 0.4);
      final prefs = await SharedPreferences.getInstance();
      final hwBroken = prefs.getBool('hw_encoder_broken') ?? false;
      final usedHw = await burnOverlay(
        videoPath: videoPath,
        listPath: plan.listPath,
        outPath: out,
        width: ow,
        height: oh,
        pad: pad,
        totalMs: totalMs,
        startMs: startMs,
        denoise: denoise,
        bitrate: (ow * oh * quality.bitrateFactor)
            .clamp(1500000, 12000000)
            .toInt(),
        mpegQ: quality.mpegQ,
        tryHardware: !hwBroken,
        isCancelled: () => cancelled,
        onProgress: (v) => _set(video, 0.4 + v * 0.55),
        onInfo: (t) {
          info = t;
          notifyListeners();
        },
      );

      if (!hwBroken && !usedHw) {
        await prefs.setBool('hw_encoder_broken', true);
      }
      _set('در حال ذخیره در گالری...', 0.97);
      await Gal.putVideo(out);
      outPath = out;
      Directory(dir).deleteSync(recursive: true);
      info = '';
      _set('تمام شد. ویدیو در گالری گوشی ذخیره شد.', 1);
    } on EngineException catch (e) {
      if (!cancelled) logError(e);
      _set(e.toString(), 0);
    } catch (e, st) {
      logError(e, st);
      _set('خطا: $e', 0);
    }
    await BackgroundKeeper.stop();
    running = false;
    notifyListeners();
  }
}
