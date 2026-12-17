import 'models.dart';
import 'word_display.dart';

enum EditAction { save, delete, split, merge, style }

class EditResult {
  const EditResult(this.action, {this.left = '', this.right = ''});

  final EditAction action;
  final String left;
  final String right;
}

int _wordCount(String s) =>
    s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

/// Applies the action chosen in the edit dialog to the subtitle list.
void applyEditResult(
  List<SubtitleSegment> list,
  SubtitleSegment s,
  EditResult r,
) {
  switch (r.action) {
    case EditAction.save:
      break;
    case EditAction.delete:
      list.remove(s);
    case EditAction.merge:
      _mergeWithNext(list, s);
    case EditAction.split:
      _split(list, s, r.left, r.right);
    case EditAction.style:
      break;
  }
}

void _mergeWithNext(List<SubtitleSegment> list, SubtitleSegment s) {
  final i = list.indexOf(s);
  if (i < 0 || i + 1 >= list.length) return;
  final next = list[i + 1];
  final both = s.words.isNotEmpty && next.words.isNotEmpty;
  s.text = '${s.text} ${next.text}'.trim();
  s.end = next.end;
  if (both) {
    s.words = [...s.words, ...next.words];
  } else {
    rebuildWords(s);
  }
  list.removeAt(i + 1);
}

void _split(
  List<SubtitleSegment> list,
  SubtitleSegment s,
  String left,
  String right,
) {
  final i = list.indexOf(s);
  if (i < 0) return;
  final nl = _wordCount(left);
  final nr = _wordCount(right);
  final words = s.words;
  final byWords = words.length == nl + nr && nl > 0 && nr > 0;
  final total = (s.end - s.start).inMilliseconds;
  var cut = byWords
      ? words[nl].start
      : s.start +
            Duration(
              milliseconds: (total * left.length / (left.length + right.length))
                  .round(),
            );
  const margin = Duration(milliseconds: 100);
  if (cut <= s.start + margin || cut >= s.end - margin) {
    cut = s.start + (s.end - s.start) ~/ 2;
  }
  final first = SubtitleSegment(
    s.start,
    cut,
    left,
    byWords ? words.sublist(0, nl) : null,
  );
  final second = SubtitleSegment(
    cut,
    s.end,
    right,
    byWords ? words.sublist(nl) : null,
  );
  if (!byWords) {
    rebuildWords(first);
    rebuildWords(second);
  }
  first.style = s.style?.copy();
  second.style = s.style?.copy();
  list
    ..removeAt(i)
    ..insertAll(i, [first, second]);
}
