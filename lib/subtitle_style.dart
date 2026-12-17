import 'package:flutter/material.dart';

import 'subtitle_anim.dart';
import 'word_mode.dart';

/// Look of the subtitles. Sizes are fractions of the video size so the same
/// style looks identical in the preview and in the exported video.
class SubtitleStyle extends ChangeNotifier {
  String? fontFamily;
  double sizeFactor = 0.05;
  Color textColor = const Color(0xFFFFFFFF);
  Color bgColor = const Color(0xFF000000);
  double bgOpacity = 0.6;
  bool bold = false;
  bool outline = false;
  WordMode wordMode = WordMode.full;
  Color highlightColor = const Color(0xFFFFEB3B);
  SubtitleAnim anim = SubtitleAnim.none;
  double bottomFraction = 0.06;
  double centerX = 0.5;

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  SubtitleStyle copy() {
    return SubtitleStyle()
      ..fontFamily = fontFamily
      ..sizeFactor = sizeFactor
      ..textColor = textColor
      ..bgColor = bgColor
      ..bgOpacity = bgOpacity
      ..bold = bold
      ..outline = outline
      ..wordMode = wordMode
      ..highlightColor = highlightColor
      ..anim = anim
      ..bottomFraction = bottomFraction
      ..centerX = centerX;
  }

  /// Changes whenever something that affects the look changes.
  String get signature => [
    fontFamily,
    sizeFactor,
    textColor.toARGB32(),
    bgColor.toARGB32(),
    bgOpacity,
    bold,
    outline,
    wordMode.index,
    highlightColor.toARGB32(),
    anim.index,
    bottomFraction,
    centerX,
  ].join('|');

  TextStyle textStyle(double size) {
    return TextStyle(
      fontFamily: fontFamily ?? 'Roboto',
      fontSize: size,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      fontVariations: [FontVariation('wght', bold ? 700 : 400)],
      height: 1.45,
    );
  }
}
