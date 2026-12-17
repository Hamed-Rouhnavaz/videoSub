import 'package:flutter/material.dart';

import 'word_display.dart';

/// Removes the highlight markers from [text].
String stripMarkers(String text) =>
    text.replaceAll(kHlOpen, '').replaceAll(kHlClose, '');

/// Builds the subtitle text, colouring the word between the markers.
TextSpan buildSpan(String text, TextStyle base, Color highlight) {
  if (!text.contains(kHlOpen)) return TextSpan(text: text, style: base);
  final children = <TextSpan>[];
  var i = 0;
  while (i < text.length) {
    final open = text.indexOf(kHlOpen, i);
    if (open < 0) {
      children.add(TextSpan(text: text.substring(i)));
      break;
    }
    if (open > i) children.add(TextSpan(text: text.substring(i, open)));
    final close = text.indexOf(kHlClose, open);
    final end = close < 0 ? text.length : close;
    children.add(
      TextSpan(
        text: text.substring(open + 1, end),
        style: TextStyle(color: highlight),
      ),
    );
    i = close < 0 ? text.length : close + 1;
  }
  return TextSpan(style: base, children: children);
}
