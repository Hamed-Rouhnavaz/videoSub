import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const VideoSubApp());

class VideoSubApp extends StatelessWidget {
  const VideoSubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'videoSub',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const AudioTestPage(),
    );
  }
}

class AudioTestPage extends StatefulWidget {
  const AudioTestPage({super.key});

  @override
  State<AudioTestPage> createState() => _AudioTestPageState();
}

class _AudioTestPageState extends State<AudioTestPage> {
  bool _busy = false;
  String _status = 'یک ویدیو انتخاب کنید تا صدای آن به WAV تبدیل شود.';

  Future<void> _pickAndExtract() async {
    const group = XTypeGroup(label: 'ویدیو', mimeTypes: ['video/*']);
    final file = await openFile(acceptedTypeGroups: [group]);
    if (file == null) return;

    setState(() {
      _busy = true;
      _status = 'در حال استخراج صدا...';
    });

    try {
      final dir = await getTemporaryDirectory();
      final out = '${dir.path}/audio_test.wav';
      final sw = Stopwatch()..start();

      final session = await FFmpegKit.execute(
        '-y -i "${file.path}" -vn -ac 1 -ar 16000 -c:a pcm_s16le "$out"',
      );
      final code = await session.getReturnCode();
      sw.stop();

      if (ReturnCode.isSuccess(code)) {
        final size = await File(out).length();
        final seconds = (size - 44) / 32000;
        final mb = size / (1024 * 1024);
        _setStatus(
          'موفق بود.\n'
          'زمان پردازش: ${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)} ثانیه\n'
          'مدت صدا: ${seconds.toStringAsFixed(1)} ثانیه\n'
          'حجم فایل WAV: ${mb.toStringAsFixed(1)} مگابایت\n'
          'مسیر: $out',
        );
      } else {
        final output = await session.getOutput();
        _setStatus('خطا در FFmpeg (کد: $code)\n${output ?? ''}');
      }
    } catch (e) {
      _setStatus('خطا: $e');
    }
  }

  void _setStatus(String text) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = text;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('videoSub - آزمایش FFmpeg')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : _pickAndExtract,
              icon: const Icon(Icons.video_file),
              label: const Text('انتخاب ویدیو'),
            ),
            const SizedBox(height: 16),
            if (_busy) const LinearProgressIndicator(),
            const SizedBox(height: 16),
            SelectableText(_status),
          ],
        ),
      ),
    );
  }
}