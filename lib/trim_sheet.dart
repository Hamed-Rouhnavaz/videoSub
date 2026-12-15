import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'pipeline.dart';
import 'segment_list.dart' show shortTime;

Future<void> showTrimSheet(
  BuildContext context, {
  required Pipeline pipeline,
  required Duration total,
  required Duration Function() current,
  required ValueChanged<Duration> onSeek,
}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (_) => _TrimSheet(
      pipeline: pipeline,
      total: total,
      current: current,
      onSeek: onSeek,
    ),
  );
}

class _TrimSheet extends StatefulWidget {
  const _TrimSheet({
    required this.pipeline,
    required this.total,
    required this.current,
    required this.onSeek,
  });

  final Pipeline pipeline;
  final Duration total;
  final Duration Function() current;
  final ValueChanged<Duration> onSeek;

  @override
  State<_TrimSheet> createState() => _TrimSheetState();
}

class _TrimSheetState extends State<_TrimSheet> {
  late final double _max = widget.total.inMilliseconds.toDouble();
  late RangeValues _range;

  double _c(double v) => v.clamp(0.0, _max).toDouble();

  @override
  void initState() {
    super.initState();
    final p = widget.pipeline;
    _range = RangeValues(
      _c(p.trimStartMs.toDouble()),
      _c(p.trimEndMs?.toDouble() ?? _max),
    );
  }

  void _apply(RangeValues v) {
    final p = widget.pipeline;
    setState(() => _range = v);
    p.trimStartMs = v.start.round();
    p.trimEndMs = v.end.round() >= _max.round() ? null : v.end.round();
    p.refresh();
  }

  void _setStart() {
    final cur = widget.current().inMilliseconds.toDouble();
    final upper = math.max(0.0, _range.end - 500);
    _apply(RangeValues(cur.clamp(0.0, upper).toDouble(), _range.end));
  }

  void _setEnd() {
    final cur = widget.current().inMilliseconds.toDouble();
    final lower = math.min(_max, _range.start + 500);
    _apply(RangeValues(_range.start, cur.clamp(lower, _max).toDouble()));
  }

  Duration _d(double ms) => Duration(milliseconds: ms.round());

  @override
  Widget build(BuildContext context) {
    final len = _d(_range.end - _range.start);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('برش ویدیو (فایل اصلی دست‌نخورده می‌ماند)'),
            RangeSlider(
              values: _range,
              max: _max,
              onChanged: _apply,
              onChangeEnd: (v) => widget.onSeek(_d(v.start)),
            ),
            Text(
              'از ${shortTime(_d(_range.start))} تا ${shortTime(_d(_range.end))}'
              ' | طول: ${shortTime(len)}',
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonal(
                  onPressed: _setStart,
                  child: const Text('شروع از موقعیت فعلی'),
                ),
                FilledButton.tonal(
                  onPressed: _setEnd,
                  child: const Text('پایان در موقعیت فعلی'),
                ),
                TextButton(
                  onPressed: () => _apply(RangeValues(0, _max)),
                  child: const Text('بدون برش'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
