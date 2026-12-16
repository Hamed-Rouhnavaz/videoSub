import 'package:flutter/material.dart';

/// Removes punctuation from both ends of a tapped word.
String cleanWord(String w) {
  return w.replaceAll(
    RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true),
    '',
  );
}

/// Shows [text] as separate words; tapping a word calls [onWord].
class TappableWords extends StatelessWidget {
  const TappableWords({super.key, required this.text, required this.onWord});

  final String text;
  final ValueChanged<String> onWord;

  @override
  Widget build(BuildContext context) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return Wrap(
      spacing: 6,
      runSpacing: 2,
      children: [
        for (final w in words)
          InkWell(
            onTap: () => onWord(cleanWord(w)),
            child: Text(w),
          ),
      ],
    );
  }
}
