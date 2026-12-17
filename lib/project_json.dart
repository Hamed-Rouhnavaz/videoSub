import 'dart:ui' show Color;

import 'models.dart';
import 'sticker_item.dart';
import 'subtitle_style.dart';
import 'subtitle_anim.dart';
import 'word_mode.dart';

int _ms(Duration d) => d.inMilliseconds;

Duration _dur(Object? v) => Duration(milliseconds: (v as num).round());

List<Map<String, dynamic>> segmentsToJson(List<SubtitleSegment> list) {
  return [
    for (final s in list)
      {
        'start': _ms(s.start),
        'end': _ms(s.end),
        'text': s.text,
        'orig': s.original,
        'style': s.style == null ? null : styleToJson(s.style!),
        'words': [
          for (final w in s.words)
            {'t': w.text, 's': _ms(w.start), 'e': _ms(w.end)},
        ],
      },
  ];
}

List<SubtitleSegment> segmentsFromJson(Object? raw) {
  final out = <SubtitleSegment>[];
  for (final item in (raw as List<dynamic>? ?? [])) {
    final m = item as Map<String, dynamic>;
    final words = <WordTiming>[];
    for (final w in (m['words'] as List<dynamic>? ?? [])) {
      final wm = w as Map<String, dynamic>;
      words.add(WordTiming(wm['t'] as String, _dur(wm['s']), _dur(wm['e'])));
    }
    final seg = SubtitleSegment(
      _dur(m['start']),
      _dur(m['end']),
      m['text'] as String,
      words,
    );
    seg.original = m['orig'] as String?;
    final rawStyle = m['style'];
    if (rawStyle != null) {
      final custom = SubtitleStyle();
      applyStyleJson(custom, rawStyle);
      seg.style = custom;
    }
    out.add(seg);
  }
  return out;
}

List<Map<String, dynamic>> stickersToJson(List<StickerItem> list) {
  return [
    for (final k in list)
      {
        'emoji': k.emoji,
        'image': k.imagePath?.split('/').last,
        'start': _ms(k.start),
        'end': _ms(k.end),
        'cx': k.cx,
        'cy': k.cy,
        'size': k.size,
        'rotation': k.rotation,
        'color': k.color,
        'font': k.font,
      },
  ];
}

List<StickerItem> stickersFromJson(Object? raw, String dir) {
  final out = <StickerItem>[];
  for (final item in (raw as List<dynamic>? ?? [])) {
    final m = item as Map<String, dynamic>;
    final image = m['image'] as String?;
    out.add(
      StickerItem(
        emoji: m['emoji'] as String?,
        imagePath: image == null ? null : '$dir/$image',
        start: _dur(m['start']),
        end: _dur(m['end']),
        cx: (m['cx'] as num).toDouble(),
        cy: (m['cy'] as num).toDouble(),
        size: (m['size'] as num).toDouble(),
        rotation: (m['rotation'] as num).toDouble(),
        color: m['color'] as int? ?? 0xFFFFFFFF,
        font: m['font'] as String?,
      ),
    );
  }
  return out;
}

Map<String, dynamic> styleToJson(SubtitleStyle s) {
  return {
    'font': s.fontFamily,
    'size': s.sizeFactor,
    'text': s.textColor.toARGB32(),
    'bg': s.bgColor.toARGB32(),
    'bgOpacity': s.bgOpacity,
    'bold': s.bold,
    'outline': s.outline,
    'bottom': s.bottomFraction,
    'x': s.centerX,
    'mode': s.wordMode.name,
    'hl': s.highlightColor.toARGB32(),
    'anim': s.anim.name,
  };
}

void applyStyleJson(SubtitleStyle s, Object? raw) {
  final m = (raw as Map<String, dynamic>?) ?? {};
  s.fontFamily = m['font'] as String?;
  s.sizeFactor = (m['size'] as num?)?.toDouble() ?? s.sizeFactor;
  s.textColor = Color((m['text'] as int?) ?? s.textColor.toARGB32());
  s.bgColor = Color((m['bg'] as int?) ?? s.bgColor.toARGB32());
  s.bgOpacity = (m['bgOpacity'] as num?)?.toDouble() ?? s.bgOpacity;
  s.bold = m['bold'] as bool? ?? s.bold;
  s.outline = m['outline'] as bool? ?? s.outline;
  s.centerX = (m['x'] as num?)?.toDouble() ?? 0.5;
  s.bottomFraction = (m['bottom'] as num?)?.toDouble() ?? s.bottomFraction;
  s.highlightColor = Color((m['hl'] as int?) ?? s.highlightColor.toARGB32());
  s.anim = SubtitleAnim.values.firstWhere(
    (e) => e.name == m['anim'],
    orElse: () => SubtitleAnim.none,
  );
  s.wordMode = WordMode.values.firstWhere(
    (e) => e.name == m['mode'],
    orElse: () => WordMode.full,
  );
}
