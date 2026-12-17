import 'package:flutter/material.dart';

import 'segment_list.dart' show shortTime;

/// A time slider under the video.
class SeekBar extends StatefulWidget {
  const SeekBar({
    super.key,
    required this.position,
    required this.total,
    required this.onSeek,
  });

  final ValueNotifier<Duration> position;
  final Duration total;
  final ValueChanged<Duration> onSeek;

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final max = widget.total.inMilliseconds.toDouble();
    return ValueListenableBuilder<Duration>(
      valueListenable: widget.position,
      builder: (context, pos, _) {
        final value = (_drag ?? pos.inMilliseconds.toDouble())
            .clamp(0.0, max)
            .toDouble();
        return Row(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(shortTime(Duration(milliseconds: value.round()))),
            ),
            Expanded(
              child: Slider(
                value: value,
                max: max,
                onChanged: (v) => setState(() => _drag = v),
                onChangeEnd: (v) {
                  widget.onSeek(Duration(milliseconds: v.round()));
                  setState(() => _drag = null);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(shortTime(widget.total)),
            ),
          ],
        );
      },
    );
  }
}
