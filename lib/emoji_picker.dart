import 'package:flutter/material.dart';

const List<String> kEmojis = [
  '\u{1F600}',
  '\u{1F602}',
  '\u{1F60D}',
  '\u{1F60E}',
  '\u{1F970}',
  '\u{1F62D}',
  '\u{1F621}',
  '\u{1F914}',
  '\u{1F631}',
  '\u{1F64F}',
  '\u{1F44D}',
  '\u{1F44F}',
  '\u{1F64C}',
  '\u{1F4AA}',
  '\u2764\uFE0F',
  '\u{1F494}',
  '\u{1F525}',
  '\u2B50',
  '\u2728',
  '\u{1F389}',
  '\u{1F381}',
  '\u{1F339}',
  '\u{1F338}',
  '\u2600\uFE0F',
  '\u{1F319}',
  '\u26A1',
  '\u{1F4AF}',
  '\u2705',
  '\u274C',
  '\u2757',
  '\u2753',
  '\u{1F451}',
  '\u{1F48E}',
  '\u{1F3B5}',
  '\u{1F4CC}',
  '\u{1F514}',
  '\u{1F4A1}',
  '\u{1F4E2}',
  '\u{1F3AC}',
  '\u{1F440}',
];

Future<String?> pickEmoji(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: GridView.count(
        crossAxisCount: 7,
        padding: const EdgeInsets.all(12),
        children: [
          for (final e in kEmojis)
            InkWell(
              onTap: () => Navigator.of(sheetContext).pop(e),
              child: Center(
                child: Text(e, style: const TextStyle(fontSize: 30)),
              ),
            ),
        ],
      ),
    ),
  );
}
