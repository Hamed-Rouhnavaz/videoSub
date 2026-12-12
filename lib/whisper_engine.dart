import 'dart:io';

import 'package:whisper_wrapper/whisper_wrapper.dart';

import 'model_downloader.dart';
import 'models.dart';

class WhisperEngine implements SpeechEngine {
  WhisperEngine({this.lang = 'fa'});

  static const int modelMinBytes = 450000000;
  static const String defaultModelUrl =
      'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small.bin';

  final String lang;
  final WhisperController _controller = WhisperController();

  @override
  String get name => 'Whisper small (آفلاین)';

  @override
  int get maxChunkSeconds => 25;

  Future<String> modelPath() => _controller.getPath(WhisperModel.small);

  Future<bool> isModelReady() async {
    final f = File(await modelPath());
    return await f.exists() && await f.length() >= modelMinBytes;
  }

  Future<void> downloadModel(String url, void Function(int) onBytes) async {
    await downloadFile(
      url: url,
      destPath: await modelPath(),
      minBytes: modelMinBytes,
      onBytes: onBytes,
    );
  }

  @override
  Future<void> prepare() async {
    if (!await isModelReady()) {
      throw const EngineException('مدل هنوز آماده نیست. ابتدا دانلود کنید.');
    }
  }

  @override
  Future<List<SubtitleSegment>> transcribe(String wav, Duration offset) async {
    final result = await _controller.transcribe(
      model: WhisperModel.small,
      audioPath: wav,
      lang: lang,
      withSegments: true,
      keepModelLoaded: true,
    );
    final out = <SubtitleSegment>[];
    for (final s in result?.transcription.segments ?? []) {
      final text = s.text.trim();
      if (text.isEmpty) continue;
      out.add(SubtitleSegment(s.fromTs + offset, s.toTs + offset, text));
    }
    return out;
  }

  @override
  Future<void> release() => _controller.releaseModel();
}
