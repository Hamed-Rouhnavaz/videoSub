import 'package:flutter/material.dart';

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
  double bottomFraction = 0.06;

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  TextStyle textStyle(double size) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      fontVariations: [FontVariation('wght', bold ? 700 : 400)],
      height: 1.45,
    );
  }
}
