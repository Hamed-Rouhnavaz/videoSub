import 'package:flutter/material.dart';

import 'highlight_span.dart';
import 'text_direction.dart';
import 'subtitle_style.dart';

/// One subtitle line drawn with the chosen style.
class SubtitleText extends StatelessWidget {
  const SubtitleText({
    super.key,
    required this.text,
    required this.style,
    required this.fontSize,
  });

  final String text;
  final SubtitleStyle style;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final base = style.textStyle(fontSize);
    Widget label = Text.rich(
      buildSpan(
        text,
        base.copyWith(color: style.textColor),
        style.highlightColor,
      ),
      textAlign: TextAlign.center,
      textDirection: textDirectionFor(text),
    );
    if (style.outline) {
      final stroke = Text(
        stripMarkers(text),
        textAlign: TextAlign.center,
        textDirection: textDirectionFor(text),
        style: base.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = fontSize * 0.14
            ..strokeJoin = StrokeJoin.round
            ..color = const Color(0xFF000000),
        ),
      );
      label = Stack(children: [stroke, label]);
    }
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: fontSize * 0.6,
        vertical: fontSize * 0.25,
      ),
      decoration: BoxDecoration(
        color: style.bgColor.withValues(alpha: style.bgOpacity),
        borderRadius: BorderRadius.circular(fontSize * 0.3),
      ),
      child: label,
    );
  }
}
