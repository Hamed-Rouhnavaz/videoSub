import 'package:file_selector/file_selector.dart';

import 'audio_extractor.dart';
import 'error_log.dart';
import 'frame_presets.dart';
import 'style_prefs.dart';
import 'models.dart';
import 'pipeline.dart';

extension PipelineSetup on Pipeline {
  Future<void> pickVideo() async {
    const group = XTypeGroup(label: 'ویدیو', mimeTypes: ['video/*']);
    final file = await openFile(acceptedTypeGroups: [group]);
    if (file == null) return;
    await loadVideo(file.path);
  }

  /// Starts working on a video file (picked here or shared from another app).
  Future<void> loadVideo(String path) async {
    if (busy) return;
    segments.clear();
    stickers.clear();
    history.clear();
    projectId = null;
    projectName = null;
    trimStartMs = 0;
    trimEndMs = null;
    wavPath = null;
    videoPath = path;
    begin(Phase.extracting);
    try {
      await applyDefaultStyle(style);
      videoFrame.value = null;
      videoPad.value = false;
      final audio = await extractAudio(path, denoise: denoise);
      wavPath = audio.path;
      audioSeconds = audio.seconds;
      denoiseUsed = denoise;
      final secs = audio.seconds.toStringAsFixed(1);
      end(
        'استخراج صدا موفق بود (مدت صدا: $secs ثانیه).\n'
        'حالا «ساخت زیرنویس» را بزنید.',
      );
    } on EngineException catch (e) {
      logError(e);
      end(e.toString());
    } catch (e, st) {
      logError(e, st);
      end('خطا: $e');
    }
  }

  Future<void> downloadModel(String url) async {
    receivedBytes = 0;
    begin(Phase.downloading);
    try {
      if (await whisper.isModelReady()) {
        end('مدل از قبل آماده است.');
        return;
      }
      await whisper.downloadModel(url, (b) => receivedBytes = b);
      final ok = await whisper.isModelReady();
      end(ok ? 'مدل دانلود شد و آماده است.' : 'فایل مدل معتبر به نظر نمی‌رسد.');
    } on EngineException catch (e) {
      logError(e);
      end(e.toString());
    } catch (e, st) {
      logError(e, st);
      end('خطا: $e');
    }
  }
}
