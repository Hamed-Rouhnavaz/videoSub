import 'package:flutter/material.dart';

import 'subtitle_style.dart';
import 'subtitle_text.dart';

class SubtitleOverlay extends StatelessWidget {
  const SubtitleOverlay({
    super.key,
    required this.text,
    required this.style,
    required this.onTap,
  });

  final String? text;
  final SubtitleStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = text;
    if (t == null || t.isEmpty) return const SizedBox.shrink();
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, c) {
          return Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(
                left: 8,
                right: 8,
                bottom: c.maxHeight * style.bottomFraction,
              ),
              child: GestureDetector(
                onTap: onTap,
                child: SubtitleText(
                  text: t,
                  style: style,
                  fontSize: c.maxWidth * style.sizeFactor,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
