import 'package:path_provider/path_provider.dart';

import 'audio_chunker.dart';
import 'audio_extractor.dart';
import 'error_log.dart';
import 'glossary.dart';
import 'models.dart';
import 'pipeline.dart';
import 'word_display.dart';

extension PipelineRun on Pipeline {
  void cancel() {
    cancelRequested = true;
    refresh();
  }

  Future<void> makeSubtitles() async {
    final video = videoPath;
    if (video == null) return;
    cancelRequested = false;
    segments.clear();
    history.clear();
    chunksDone = 0;
    chunksTotal = 0;
    doneAudioMs = 0;
    totalAudioMs = 0;
    begin(Phase.analyzing);

    try {
      if (wavPath == null || denoise != denoiseUsed) {
        final audio = await extractAudio(video, denoise: denoise);
        wavPath = audio.path;
        audioSeconds = audio.seconds;
        denoiseUsed = denoise;
      }
      final wav = wavPath!;
      final glossary = await GlossaryStore.load();
      groq.prompt = buildGlossaryPrompt(glossary);
      await engine.prepare();
      final tmp = await getTemporaryDirectory();
      final plan = await splitAudio(
        wav,
        '${tmp.path}/chunks',
        engine.maxChunkSeconds,
      );
      if (plan.chunks.isEmpty) {
        end('گفتاری در صدا پیدا نشد.');
        return;
      }
      chunksTotal = plan.chunks.length;
      totalAudioMs = plan.chunks.fold(0, (a, c) => a + c.endMs - c.startMs);
      phase = Phase.transcribing;
      refresh();

      for (final c in plan.chunks) {
        if (cancelRequested) break;
        final fresh = await engine.transcribe(c.path, c.start);
        for (final s in fresh) {
          if (s.words.isEmpty) rebuildWords(s);
        }
        applyGlossary(fresh, glossary);
        segments.addAll(fresh);
        chunksDone++;
        doneAudioMs += c.endMs - c.startMs;
        refresh();
      }

      final elapsed = clock.elapsedMilliseconds / 1000;
      final factor = audioSeconds > 0 ? elapsed / audioSeconds : 0;
      end(
        '${cancelRequested ? 'متوقف شد.' : 'تمام شد.'}\n'
        '${segments.length} بخش زیرنویس '
        '(${plan.skipped} تکه‌ی بی‌صدا رد شد)\n'
        'زمان پردازش: ${elapsed.toStringAsFixed(1)} ثانیه '
        '(${factor.toStringAsFixed(2)} برابر مدت صدا)',
      );
    } on EngineException catch (e) {
      logError(e);
      end(e.toString());
    } catch (e, st) {
      logError(e, st);
      end('خطا: $e');
    } finally {
      await engine.release();
    }
  }
}
