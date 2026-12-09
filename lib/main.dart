import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:whisper_wrapper/whisper_wrapper.dart';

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
  final WhisperController _whisper = WhisperController();
  bool _busy = false;
  String? _wavPath;
  double _audioSeconds = 0;
  double _progress = 0;
  String _status = 'یک ویدیو انتخاب کنید تا صدای آن به WAV تبدیل شود.';
  String _result = '';

  Future<void> _pickAndExtract() async {
    const group = XTypeGroup(label: 'ویدیو', mimeTypes: ['video/*']);
    final file = await openFile(acceptedTypeGroups: [group]);
    if (file == null) return;

    setState(() {
      _busy = true;
      _wavPath = null;
      _result = '';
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
        if (!mounted) return;
        setState(() {
          _busy = false;
          _wavPath = out;
          _audioSeconds = seconds;
          _status =
              'استخراج صدا موفق بود.\n'
              'زمان پردازش: ${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)} ثانیه\n'
              'مدت صدا: ${seconds.toStringAsFixed(1)} ثانیه\n'
              'حالا دکمه‌ی تبدیل به متن را بزنید.';
        });
      } else {
        final output = await session.getOutput();
        _setStatus('خطا در FFmpeg (کد: $code)\n${output ?? ''}');
      }
    } catch (e) {
      _setStatus('خطا: $e');
    }
  }

  Future<void> _transcribe() async {
    final wav = _wavPath;
    if (wav == null) return;

    setState(() {
      _busy = true;
      _progress = 0;
      _result = '';
      _status =
          'در حال تبدیل صدا به متن...\n'
          'بار اول مدل دانلود می‌شود (حدود ۴۶۶ مگابایت)، بهتر است روی Wi-Fi باشید.';
    });

    try {
      final sw = Stopwatch()..start();
      final result = await _whisper.transcribe(
        model: WhisperModel.small,
        audioPath: wav,
        lang: 'fa',
        withSegments: true,
        onProgress: (percent) {
          if (!mounted) return;
          setState(() => _progress = percent.toDouble());
        },
      );
      sw.stop();

      final buffer = StringBuffer();
      for (final s in result?.transcription.segments ?? []) {
        buffer.writeln(
          '${_fmt(s.fromTs)} --> ${_fmt(s.toTs)}\n${s.text.trim()}\n',
        );
      }
      final elapsed = sw.elapsedMilliseconds / 1000;
      final factor = _audioSeconds > 0 ? elapsed / _audioSeconds : 0;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status =
            'تبدیل به متن تمام شد.\n'
            'زمان پردازش: ${elapsed.toStringAsFixed(1)} ثانیه\n'
            'نسبت به مدت صدا: ${factor.toStringAsFixed(2)} برابر';
        _result = buffer.isEmpty
            ? (result?.transcription.text ?? '')
            : buffer.toString();
      });
    } catch (e) {
      _setStatus('خطا: $e');
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    final ms = (d.inMilliseconds % 1000).toString().padLeft(3, '0');
    return '$m:$s.$ms';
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
      appBar: AppBar(title: const Text('videoSub - آزمایش')),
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
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: (_busy || _wavPath == null) ? null : _transcribe,
              icon: const Icon(Icons.subtitles),
              label: const Text('تبدیل به متن (Whisper)'),
            ),
            const SizedBox(height: 16),
            if (_busy)
              LinearProgressIndicator(
                value: _progress > 0 ? _progress / 100 : null,
              ),
            const SizedBox(height: 16),
            SelectableText(_status),
            const SizedBox(height: 16),
            SelectableText(_result),
          ],
        ),
      ),
    );
  }
}