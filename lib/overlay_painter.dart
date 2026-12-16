import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'highlight_span.dart';
import 'text_direction.dart';
import 'sticker_item.dart';
import 'subtitle_style.dart';

/// Draws one overlay frame (stickers and subtitle) like the preview does.
void paintOverlay(
  Canvas canvas,
  Size size,
  SubtitleStyle style,
  String? text,
  List<StickerItem> stickers,
  Map<String, ui.Image> images,
) {
  for (final s in stickers) {
    _paintSticker(canvas, size, s, images);
  }
  if (text != null && text.isNotEmpty) {
    _paintSubtitle(canvas, size, style, text);
  }
}

void _paintSubtitle(Canvas canvas, Size size, SubtitleStyle style, String text) {
  final fs = size.width * style.sizeFactor;
  final padH = fs * 0.6;
  final padV = fs * 0.25;
  final base = style.textStyle(fs);

  TextPainter make(InlineSpan span) {
    return TextPainter(
      text: span,
      textDirection: textDirectionFor(text),
      textAlign: TextAlign.center,
    )..layout(maxWidth: size.width * 0.956 - padH * 2);
  }

  final fill = make(buildSpan(
    text,
    base.copyWith(color: style.textColor),
    style.highlightColor,
  ));
  final w = fill.width + padH * 2;
  final h = fill.height + padV * 2;
  final left = (size.width - w) / 2;
  final top = size.height - size.height * style.bottomFraction - h;
  final box = RRect.fromRectAndRadius(
    Rect.fromLTWH(left, top, w, h),
    Radius.circular(fs * 0.3),
  );
  canvas.drawRRect(
    box,
    Paint()..color = style.bgColor.withValues(alpha: style.bgOpacity),
  );
  final at = Offset(left + padH, top + padV);
  if (style.outline) {
    make(TextSpan(
      text: stripMarkers(text),
      style: base.copyWith(
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = fs * 0.14
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFF000000),
      ),
    )).paint(canvas, at);
  }
  fill.paint(canvas, at);
}

void _paintSticker(
  Canvas canvas,
  Size size,
  StickerItem s,
  Map<String, ui.Image> images,
) {
  final side = s.size * size.width;
  canvas.save();
  canvas.translate(s.cx * size.width, s.cy * size.height);
  canvas.rotate(s.rotation);
  final path = s.imagePath;
  if (path != null) {
    final img = images[path];
    if (img != null) {
      paintImage(
        canvas: canvas,
        rect: Rect.fromCenter(center: Offset.zero, width: side, height: side),
        image: img,
        fit: BoxFit.contain,
      );
    }
  } else {
    final tp = TextPainter(
      text: TextSpan(
        text: s.emoji ?? '',
        style: const TextStyle(fontSize: 100),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final longest = tp.width > tp.height ? tp.width : tp.height;
    canvas.scale(side / longest);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
  }
  canvas.restore();
}
