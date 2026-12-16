import 'subtitle_style.dart';

class EngineException implements Exception {
  const EngineException(this.message);

  final String message;

  @override
  String toString() => message;
}

class WordTiming {
  WordTiming(this.text, this.start, this.end);

  String text;
  Duration start;
  Duration end;
}

class SubtitleSegment {
  SubtitleSegment(this.start, this.end, this.text, [List<WordTiming>? words])
      : words = words ?? [];

  Duration start;
  Duration end;
  String text;
  List<WordTiming> words;
  String? original;
  List<WordTiming>? originalWords;
  SubtitleStyle? style;
}

abstract class SpeechEngine {
  String get name;

  /// Longest audio piece (in seconds) this engine should receive at once.
  int get maxChunkSeconds;

  Future<void> prepare();

  Future<List<SubtitleSegment>> transcribe(String wavPath, Duration offset);

  Future<void> release();
}
