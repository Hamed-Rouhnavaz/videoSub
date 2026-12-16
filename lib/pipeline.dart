import 'dart:async';

import 'package:flutter/foundation.dart';

import 'models.dart';
import 'sticker_store.dart';
import 'undo_history.dart';
import 'subtitle_style.dart';
import 'groq_engine.dart';
import 'whisper_engine.dart';

enum Phase { idle, extracting, downloading, analyzing, transcribing }

class Pipeline extends ChangeNotifier {
  final WhisperEngine whisper = WhisperEngine();
  final GroqEngine groq = GroqEngine();
  bool useOnline = true;
  bool denoise = false;
  bool denoiseUsed = false;
  SpeechEngine get engine => useOnline ? groq : whisper;
  final List<SubtitleSegment> segments = [];
  final Stopwatch clock = Stopwatch();
  final SubtitleStyle style = SubtitleStyle();
  final StickerStore stickers = StickerStore();
  final UndoHistory history = UndoHistory();
  Timer? _ticker;

  Phase phase = Phase.idle;
  bool cancelRequested = false;
  String? videoPath;
  String? projectId;
  String? projectName;
  int trimStartMs = 0;
  int? trimEndMs;
  String? wavPath;
  double audioSeconds = 0;
  int receivedBytes = 0;
  int chunksDone = 0;
  int chunksTotal = 0;
  int doneAudioMs = 0;
  int totalAudioMs = 0;
  String status = 'یک ویدیو انتخاب کنید.';

  bool get busy => phase != Phase.idle;

  void refresh() => notifyListeners();

  void begin(Phase p) {
    phase = p;
    clock
      ..reset()
      ..start();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => refresh());
    refresh();
  }

  void end(String text) {
    _ticker?.cancel();
    _ticker = null;
    clock.stop();
    phase = Phase.idle;
    status = text;
    refresh();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
