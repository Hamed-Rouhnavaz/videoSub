import 'pipeline.dart';

extension PipelineText on Pipeline {
  String get shownStatus {
    final secs = clock.elapsed.inSeconds;
    switch (phase) {
      case Phase.idle:
        return status;
      case Phase.extracting:
        return 'در حال استخراج صدا...';
      case Phase.downloading:
        if (receivedBytes == 0) {
          return 'در حال اتصال به سرور...\n$secs ثانیه گذشته\n'
              '(اگر بعد از ۲۰ ثانیه پیام خطا نیامد، VPN را چک کنید)';
        }
        final mb = (receivedBytes / 1048576).toStringAsFixed(0);
        return 'در حال دانلود مدل...\n'
            '$mb مگابایت از حدود ۴۶۶ مگابایت\n$secs ثانیه گذشته';
      case Phase.analyzing:
        return 'در حال تحلیل صدا و پیدا کردن سکوت‌ها...\n$secs ثانیه گذشته';
      case Phase.transcribing:
        final pct = totalAudioMs > 0 ? doneAudioMs * 100 / totalAudioMs : 0.0;
        var eta = '؟';
        if (doneAudioMs > 0) {
          final left = clock.elapsedMilliseconds *
              (totalAudioMs - doneAudioMs) /
              doneAudioMs /
              1000;
          eta = left.round().toString();
        }
        return 'در حال ساخت زیرنویس (${engine.name})...\n'
            'تکه $chunksDone از $chunksTotal (${pct.toStringAsFixed(0)}٪)\n'
            'گذشته: $secs ثانیه | باقی‌مانده تقریبی: $eta ثانیه\n'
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
