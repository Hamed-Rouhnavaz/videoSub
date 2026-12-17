import 'package:flutter/material.dart';

import 'find_replace.dart';
import 'models.dart';

/// Returns the number of replacements made, or null if nothing was changed.
Future<int?> showFindDialog(
  BuildContext context,
  List<SubtitleSegment> segs, {
  String initial = '',
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _FindDialog(segs: segs, initial: initial),
  );
}

class _FindDialog extends StatefulWidget {
  const _FindDialog({required this.segs, required this.initial});

  final List<SubtitleSegment> segs;
  final String initial;

  @override
  State<_FindDialog> createState() => _FindDialogState();
}

class _FindDialogState extends State<_FindDialog> {
  late final TextEditingController _find = TextEditingController(
    text: widget.initial,
  );
  final TextEditingController _with = TextEditingController();

  @override
  void dispose() {
    _find.dispose();
    _with.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _find.text.trim();
    final count = query.isEmpty ? 0 : countMatches(widget.segs, query);
    return AlertDialog(
      title: const Text('پیدا و جایگزین'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _find,
              autofocus: widget.initial.isEmpty,
              decoration: const InputDecoration(labelText: 'کلمه یا عبارت'),
              onChanged: (_) => setState(() {}),
            ),
            TextField(
              controller: _with,
              autofocus: widget.initial.isNotEmpty,
              decoration: const InputDecoration(
                labelText: 'جایگزین (خالی = حذف)',
              ),
            ),
            const SizedBox(height: 12),
            Text(query.isEmpty ? '' : '$count مورد پیدا شد'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('بستن'),
        ),
        FilledButton(
          onPressed: count == 0
              ? null
              : () {
                  final n = replaceAllText(widget.segs, query, _with.text);
                  Navigator.of(context).pop(n);
                },
          child: const Text('جایگزینی همه'),
        ),
      ],
    );
  }
}
