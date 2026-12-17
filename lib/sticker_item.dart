/// A sticker (emoji or image) shown on the video between [start] and [end].
/// Position and size are fractions of the video size.
class StickerItem {
  StickerItem({
    this.emoji,
    this.imagePath,
    required this.start,
    required this.end,
    this.cx = 0.5,
    this.cy = 0.5,
    this.size = 0.2,
    this.rotation = 0,
    this.color = 0xFFFFFFFF,
    this.font,
  });

  String? emoji;
  int color;
  String? font;

  bool get isText =>
      RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(emoji ?? '');
  String? imagePath;
  Duration start;
  Duration end;
  double cx;
  double cy;
  double size;
  double rotation;
  double baseSize = 0.2;
  double baseRotation = 0;

  bool visibleAt(Duration t) => t >= start && t < end;
}
