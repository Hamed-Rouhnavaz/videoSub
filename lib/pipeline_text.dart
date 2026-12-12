import 'pipeline.dart';

extension PipelineText on Pipeline {
  String get shownStatus {
    switch (phase) {
      case Phase.idle:
        return status;
      case Phase.extracting:
        return 'در حال استخراج صدا...';
      case Phase.downloading:
        if (receivedBytes == 0) {
          return 'در حال اتصال به سرور مدل...\n'
              '(اگر پیام خطا نیامد، VPN را چک کنید)';
        }
        final mb = (receivedBytes / 1048576).toStringAsFixed(0);
        return 'در حال دانلود مدل: $mb مگابایت از حدود ۴۶۶ مگابایت';
      case Phase.analyzing:
        return 'در حال تحلیل صدا و پیدا کردن سکوت‌ها...';
      case Phase.transcribing:
        return 'در حال ساخت زیرنویس (${engine.name})\n'
            'تکه $chunksDone از $chunksTotal | '
            'بخش‌های زیرنویس تا اینجا: ${segments.length}'
            '${cancelRequested ? '\nدر حال توقف پس از تکه‌ی جاری...' : ''}';
    }
  }

  double? get barValue {
    if (phase == Phase.downloading && receivedBytes > 0) {
      return (receivedBytes / 487600000).clamp(0.0, 1.0).toDouble();
    }
    if (phase == Phase.transcribing && totalAudioMs > 0) {
      return (doneAudioMs / totalAudioMs).clamp(0.0, 1.0).toDouble();
    }
    return null;
  }
}
