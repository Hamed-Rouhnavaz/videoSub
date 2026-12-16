import 'models.dart';

List<WordTiming> _copyWords(List<WordTiming> src) {
  return [for (final w in src) WordTiming(w.text, w.start, w.end)];
}

SubtitleSegment _copyOne(SubtitleSegment s) {
  final c = SubtitleSegment(s.start, s.end, s.text, _copyWords(s.words));
  c.original = s.original;
  final ow = s.originalWords;
  c.originalWords = ow == null ? null : _copyWords(ow);
  c.style = s.style?.copy();
  return c;
}

/// A deep copy of the subtitle list.
List<SubtitleSegment> copySegments(List<SubtitleSegment> src) {
  return [for (final s in src) _copyOne(s)];
}

/// The last subtitle lists, so a change can be taken back.
class UndoHistory {
  final List<List<SubtitleSegment>> _stack = [];

  bool get canUndo => _stack.isNotEmpty;

  void save(List<SubtitleSegment> snapshot) {
    _stack.add(snapshot);
    if (_stack.length > 30) _stack.removeAt(0);
  }

  List<SubtitleSegment>? pop() {
    return _stack.isEmpty ? null : _stack.removeLast();
  }

  void clear() => _stack.clear();
}
