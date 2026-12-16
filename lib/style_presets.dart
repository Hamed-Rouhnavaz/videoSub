import 'package:flutter/material.dart';

import 'font_catalog.dart';
import 'subtitle_style.dart';
import 'word_mode.dart';

class StylePreset {
  const StylePreset({
    required this.name,
    this.font,
    required this.size,
    required this.text,
    required this.bg,
    required this.bgOpacity,
    required this.bold,
    required this.outline,
    required this.bottom,
    required this.mode,
    this.highlight = const Color(0xFFFFEB3B),
  });

  final String name;
  final String? font;
  final double size;
  final Color text;
  final Color bg;
  final double bgOpacity;
  final bool bold;
  final bool outline;
  final double bottom;
  final WordMode mode;
  final Color highlight;
}

const List<StylePreset> kPresets = [
  StylePreset(
    name: 'کلاسیک',
    font: 'Vazirmatn',
    size: 0.05,
    text: Color(0xFFFFFFFF),
    bg: Color(0xFF000000),
    bgOpacity: 0.6,
    bold: false,
    outline: false,
    bottom: 0.06,
    mode: WordMode.full,
  ),
  StylePreset(
    name: 'بدون پس‌زمینه',
    font: 'Vazirmatn',
    size: 0.055,
    text: Color(0xFFFFFFFF),
    bg: Color(0xFF000000),
    bgOpacity: 0,
    bold: true,
    outline: true,
    bottom: 0.08,
    mode: WordMode.full,
  ),
  StylePreset(
    name: 'زرد سینمایی',
    font: 'Vazirmatn',
    size: 0.05,
    text: Color(0xFFFFEB3B),
    bg: Color(0xFF000000),
    bgOpacity: 0,
    bold: true,
    outline: true,
    bottom: 0.07,
    mode: WordMode.full,
  ),
  StylePreset(
    name: 'شبکه اجتماعی',
    font: 'Lalezar',
    size: 0.065,
    text: Color(0xFFFFFFFF),
    bg: Color(0xFF000000),
    bgOpacity: 0,
    bold: false,
    outline: true,
    bottom: 0.22,
    mode: WordMode.highlight,
  ),
  StylePreset(
    name: 'تک‌کلمه بزرگ',
    font: 'Lalezar',
    size: 0.1,
    text: Color(0xFFFFFFFF),
    bg: Color(0xFF000000),
    bgOpacity: 0,
    bold: false,
    outline: true,
    bottom: 0.4,
    mode: WordMode.single,
  ),
  StylePreset(
    name: 'روشن مینیمال',
    font: 'Vazirmatn',
    size: 0.045,
    text: Color(0xFF000000),
    bg: Color(0xFFFFFFFF),
    bgOpacity: 0.85,
    bold: false,
    outline: false,
    bottom: 0.06,
    mode: WordMode.full,
  ),
];

/// Applies a ready-made look. A font that was not downloaded is skipped.
void applyPreset(SubtitleStyle s, StylePreset p) {
  final font = p.font;
  final hasFont = font == null || kFonts.any((f) => f.family == font);
  s.update(() {
    if (hasFont) s.fontFamily = font;
    s.sizeFactor = p.size;
    s.textColor = p.text;
    s.bgColor = p.bg;
    s.bgOpacity = p.bgOpacity;
    s.bold = p.bold;
    s.outline = p.outline;
    s.bottomFraction = p.bottom;
    s.wordMode = p.mode;
    s.highlightColor = p.highlight;
  });
}
