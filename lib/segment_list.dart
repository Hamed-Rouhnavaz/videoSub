import 'package:flutter/material.dart';

import 'models.dart';
import 'word_text.dart';

String shortTime(Duration d) {
  final m = d.inMinutes.toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  final t = ((d.inMilliseconds % 1000) ~/ 100).toString();
  return '$m:$s.$t';
}

class SegmentList extends StatelessWidget {
  const SegmentList({
    super.key,
    required this.segments,
    required this.current,
    required this.onSeek,
    required this.onEdit,
    required this.onWord,
  });

  final List<SubtitleSegment> segments;
  final int current;
  final ValueChanged<SubtitleSegment> onSeek;
  final ValueChanged<SubtitleSegment> onEdit;
  final ValueChanged<String> onWord;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: segments.length,
      itemBuilder: (context, i) {
        final s = segments[i];
        return ListTile(
          dense: true,
          selected: i == current,
          title: TappableWords(text: s.text, onWord: onWord),
          subtitle: Text('${shortTime(s.start)} - ${shortTime(s.end)}'),
          onTap: () => onSeek(s),
          trailing: IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => onEdit(s),
          ),
        );
      },
    );
  }
}
