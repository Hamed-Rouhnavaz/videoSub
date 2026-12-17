import 'package:flutter/material.dart';

import 'models.dart';
import 'segment_ops.dart';
import 'time_stepper.dart';
import 'word_display.dart';

/// Returns what the user chose, or null if the dialog was cancelled.
Future<EditResult?> showEditDialog(BuildContext context, SubtitleSegment seg) {
  return showDialog<EditResult>(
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
  String _hint = '';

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

  void _apply(String text) {
    final seg = widget.seg;
    final end = _end > _start
        ? _end
        : _start + const Duration(milliseconds: 500);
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
  }

  void _save() {
    _apply(_text.text.trim());
    Navigator.of(context).pop(const EditResult(EditAction.save));
  }

  void _style() {
    _apply(_text.text.trim());
    Navigator.of(context).pop(const EditResult(EditAction.style));
  }

  void _merge() {
    _apply(_text.text.trim());
    Navigator.of(context).pop(const EditResult(EditAction.merge));
  }

  void _split() {
    final full = _text.text;
    final c = _text.selection.baseOffset;
    final ok = c > 0 && c < full.length;
    final left = ok ? full.substring(0, c).trim() : '';
    final right = ok ? full.substring(c).trim() : '';
    if (left.isEmpty || right.isEmpty) {
      setState(
        () => _hint = 'روی متن بزنید و مکان‌نما را بین دو کلمه بگذارید.',
      );
      return;
    }
    _apply(full.trim());
    Navigator.of(context)
        .pop(EditResult(EditAction.split, left: left, right: right));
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
            if (_hint.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _hint,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: _split,
                  icon: const Icon(Icons.call_split),
                  label: const Text('جدا کردن'),
                ),
                TextButton.icon(
                  onPressed: _style,
                  icon: const Icon(Icons.palette),
                  label: const Text('استایل این زیرنویس'),
                ),
                TextButton.icon(
                  onPressed: _merge,
                  icon: const Icon(Icons.call_merge),
                  label: const Text('ادغام با بعدی'),
                ),
              ],
            ),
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
          onPressed: () => nav.pop(const EditResult(EditAction.delete)),
          child: const Text('حذف'),
        ),
        TextButton(onPressed: () => nav.pop(), child: const Text('انصراف')),
        FilledButton(onPressed: _save, child: const Text('ذخیره')),
      ],
    );
  }
}
