import 'dart:io';

import 'package:flutter/material.dart';

import 'sticker_item.dart';
import 'text_direction.dart';

const TextStyle kStickerTextStyle = TextStyle(
  fontSize: 100,
  color: Colors.white,
  fontFamily: 'Vazirmatn',
  shadows: [
    Shadow(blurRadius: 8),
    Shadow(offset: Offset(3, 3)),
  ],
);

/// Draws the content of a sticker (emoji or image) in a square of [side].
class StickerView extends StatelessWidget {
  const StickerView({super.key, required this.item, required this.side});

  final StickerItem item;
  final double side;

  @override
  Widget build(BuildContext context) {
    final path = item.imagePath;
    if (path != null) {
      return Image.file(
        File(path),
        width: side,
        height: side,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) =>
            Icon(Icons.broken_image, size: side),
      );
    }
    return SizedBox(
      width: side,
      height: side,
      child: FittedBox(
        child: Text(
          item.emoji ?? '',
          textDirection: textDirectionFor(item.emoji ?? ''),
          style: kStickerTextStyle.copyWith(
            color: Color(item.color),
            fontFamily: item.font,
          ),
        ),
      ),
    );
  }
}
