import 'package:flutter/material.dart';

import 'models.dart';
import 'time_stepper.dart';
import 'word_display.dart';

/// Returns 'save', 'delete' or null (cancelled).
Future<String?> showEditDialog(BuildContext context, SubtitleSegment seg) {
  return showDialog<String>(
    context: context,
    builder: (_) => _EditDialog(seg: seg),
  );
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.seg});

  final SubtitleSegment seg;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final TextEditingController _text;
  late Duration _start;
  late Duration _end;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.seg.text);
    _start = widget.seg.start;
    _end = widget.seg.end;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final seg = widget.seg;
    final text = _text.text.trim();
    final end =
        _end > _start ? _end : _start + const Duration(milliseconds: 500);
    final rebuild = text != seg.text || (end - _start) != (seg.end - seg.start);
    final shift = _start - seg.start;
    seg.text = text;
    seg.start = _start;
    seg.end = end;
    if (rebuild) {
      rebuildWords(seg);
    } else {
      for (final w in seg.words) {
        w.start += shift;
        w.end += shift;
      }
    }
    Navigator.of(context).pop('save');
  }

  @override
  Widget build(BuildContext context) {
    final nav = Navigator.of(context);
    return AlertDialog(
      title: const Text('ویرایش زیرنویس'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _text, minLines: 2, maxLines: 5),
            TimeStepper(
              label: 'شروع',
              value: _start,
              onChanged: (d) => setState(() => _start = d),
            ),
            TimeStepper(
              label: 'پایان',
              value: _end,
              onChanged: (d) => setState(() => _end = d),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => nav.pop('delete'),
          child: const Text('حذف'),
        ),
        TextButton(onPressed: () => nav.pop(), child: const Text('انصراف')),
        FilledButton(onPressed: _save, child: const Text('ذخیره')),
      ],
    );
  }
}
