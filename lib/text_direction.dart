import 'package:flutter/painting.dart';

/// Right-to-left for Persian/Arabic text, left-to-right for other languages.
TextDirection textDirectionFor(String s) {
  return RegExp(r'[\u0600-\u06FF]').hasMatch(s)
      ? TextDirection.rtl
      : TextDirection.ltr;
}
