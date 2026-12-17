import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'models.dart';
import 'srt.dart';

/// Writes the subtitles as an .srt file and opens the system share sheet.
Future<void> shareSrt(
  List<SubtitleSegment> segments, {
  int startMs = 0,
  int? endMs,
}) async {
  final dir = await getTemporaryDirectory();
  final path = '${dir.path}/videosub_subtitles.srt';
  await File(path)
      .writeAsString(buildSrt(segments, startMs: startMs, endMs: endMs));
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(path, mimeType: 'application/x-subrip')],
      subject: 'زیرنویس',
    ),
  );
}
