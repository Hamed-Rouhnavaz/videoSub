class EngineException implements Exception {
  const EngineException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SubtitleSegment {
  SubtitleSegment(this.start, this.end, this.text);

  Duration start;
  Duration end;
  String text;
}

abstract class SpeechEngine {
  String get name;

  Future<void> prepare();

  Future<List<SubtitleSegment>> transcribe(String wavPath, Duration offset);

  Future<void> release();
}
