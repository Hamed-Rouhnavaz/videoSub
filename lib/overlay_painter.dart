import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'highlight_span.dart';
import 'sticker_item.dart';
import 'sticker_view.dart';
import 'subtitle_anim.dart';
import 'subtitle_style.dart';
import 'text_direction.dart';

/// Draws one overlay frame (stickers and subtitle) like the preview does.
/// [anim] is how far the entry animation is (0 = just appeared, 1 = done).
void paintOverlay(
  Canvas canvas,
  Size size,
  SubtitleStyle style,
  String? text,
  List<StickerItem> stickers,
  Map<String, ui.Image> images,
  double anim,
) {
  for (final s in stickers) {
    _paintSticker(canvas, size, s, images);
  }
  if (text != null && text.isNotEmpty) {
    canvas.save();
    canvas.translate(size.width * (style.centerX - 0.5), 0);
    _paintSubtitle(canvas, size, style, text, anim);
    canvas.restore();
  }
}

void _paintSubtitle(
  Canvas canvas,
  Size size,
  SubtitleStyle style,
  String text,
  double anim,
) {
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

  final fill = make(
    buildSpan(
      text,
      base.copyWith(color: style.textColor),
      style.highlightColor,
    ),
  );
  final w = fill.width + padH * 2;
  final h = fill.height + padV * 2;
  final left = (size.width - w) / 2;
  final top = size.height - size.height * style.bottomFraction - h;
  final e = Curves.easeOutCubic.transform(anim.clamp(0.0, 1.0).toDouble());
  final fx = animEffect(style.anim, e);

  canvas.save();
  canvas.translate(left + w / 2, top + h / 2 + fx.dy * fs * 2);
  canvas.scale(fx.scale);
  canvas.translate(-(left + w / 2), -(top + h / 2));
  final faded = fx.opacity < 0.999;
  if (faded) {
    canvas.saveLayer(
      Rect.fromLTWH(left - fs, top - fs, w + fs * 2, h + fs * 2),
      Paint()
        ..color = Color.fromARGB((fx.opacity * 255).round(), 255, 255, 255),
    );
  }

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
    make(
      TextSpan(
        text: stripMarkers(text),
        style: base.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = fs * 0.14
            ..strokeJoin = StrokeJoin.round
            ..color = const Color(0xFF000000),
        ),
      ),
    ).paint(canvas, at);
  }
  fill.paint(canvas, at);

  if (faded) canvas.restore();
  canvas.restore();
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
        style: kStickerTextStyle.copyWith(
          color: Color(s.color),
          fontFamily: s.font,
        ),
      ),
      textDirection: textDirectionFor(s.emoji ?? ''),
    )..layout();
    final longest = tp.width > tp.height ? tp.width : tp.height;
    canvas.scale(side / longest);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
  }
  canvas.restore();
}
