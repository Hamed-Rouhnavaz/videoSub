/// Output quality presets for the exported video.
enum ExportQuality {
  fast('سریع و کم‌حجم', 'ضلع بلند ۷۲۰ پیکسل؛ ساخت سریع‌تر', 720, 8, 1),
  medium('متوسط', 'ضلع بلند ۱۲۸۰ پیکسل؛ پیشنهادی', 1280, 4, 2),
  high('بالا', 'ضلع بلند ۱۹۲۰ پیکسل؛ کندتر و پرحجم‌تر', 1920, 2, 4);

  const ExportQuality(
    this.label,
    this.hint,
    this.maxSide,
    this.mpegQ,
    this.bitrateFactor,
  );

  final String label;
  final String hint;

  /// Longest side of the output video in pixels.
  final int maxSide;

  /// MPEG-4 quality scale: smaller numbers mean better quality.
  final int mpegQ;

  /// Hardware encoder bitrate = width * height * this factor.
  final int bitrateFactor;
}
