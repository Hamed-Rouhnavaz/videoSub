import 'dart:async';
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
  static const int _modelMinBytes = 450000000;
  static const double _modelApproxBytes = 487600000;
  static const String _defaultModelUrl =
      'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small.bin';

  final WhisperController _whisper = WhisperController();
  final TextEditingController _urlController =
      TextEditingController(text: _defaultModelUrl);
  final Stopwatch _clock = Stopwatch();
  Timer? _ticker;

  bool _busy = false;
  bool _downloading = false;
  bool _transcribing = false;
  String? _wavPath;
  double _audioSeconds = 0;
  double _progress = 0;
  int _receivedBytes = 0;
  String _status = 'یک ویدیو انتخاب کنید تا صدای آن به WAV تبدیل شود.';
  String _result = '';

  @override
  void dispose() {
    _ticker?.cancel();
    _urlController.dispose();
    super.dispose();
  }

  void _startTicker() {
    _clock
      ..reset()
      ..start();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
    _clock.stop();
  }

  void _finish(String text) {
    _stopTicker();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _downloading = false;
      _transcribing = false;
      _status = text;
    });
  }

  Future<bool> _modelReady() async {
    final f = File(await _whisper.getPath(WhisperModel.small));
    return await f.exists() && await f.length() >= _modelMinBytes;
  }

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
        _wavPath = out;
        _audioSeconds = seconds;
        _finish(
          'استخراج صدا موفق بود.\n'
          'زمان پردازش: ${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)} ثانیه\n'
          'مدت صدا: ${seconds.toStringAsFixed(1)} ثانیه\n'
          'اگر مدل آماده است، تبدیل به متن را بزنید؛ وگرنه اول مدل را دانلود کنید.',
        );
      } else {
        final output = await session.getOutput();
        _finish('خطا در FFmpeg (کد: $code)\n${output ?? ''}');
      }
    } catch (e) {
      _finish('خطا: $e');
    }
  }

  Future<void> _downloadModel() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      _finish('آدرس مدل خالی است.');
      return;
    }

    setState(() {
      _busy = true;
      _downloading = true;
      _receivedBytes = 0;
      _result = '';
    });
    _startTicker();

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final dest = await _whisper.getPath(WhisperModel.small);
      final tmp = File('$dest.part');
      await tmp.parent.create(recursive: true);
      if (await tmp.exists()) await tmp.delete();

      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode != 200) {
        _finish('خطای سرور: کد ${response.statusCode}');
        return;
      }

      final sink = tmp.openWrite();
      try {
        await for (final chunk
            in response.timeout(const Duration(seconds: 30))) {
          sink.add(chunk);
          _receivedBytes += chunk.length;
        }
      } finally {
        await sink.flush();
        await sink.close();
      }

      if (_receivedBytes < _modelMinBytes) {
        await tmp.delete();
        _finish(
          'فایل دریافت‌شده ناقص است (${(_receivedBytes / 1048576).toStringAsFixed(1)} مگابایت). دوباره امتحان کنید.',
        );
        return;
      }

      final destFile = File(dest);
      if (await destFile.exists()) await destFile.delete();
      await tmp.rename(dest);

      _finish(
        (await _modelReady())
            ? 'مدل دانلود شد و آماده است.'
            : 'دانلود تمام شد ولی فایل مدل معتبر به نظر نمی‌رسد.',
      );
    } on TimeoutException {
      _finish('ارتباط با سرور قطع شد یا داده‌ای نرسید (مهلت تمام شد).');
    } catch (e) {
      _finish('خطا در دانلود مدل: $e');
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _transcribe() async {
    final wav = _wavPath;
    if (wav == null) return;

    if (!await _modelReady()) {
      _finish('مدل هنوز آماده نیست. ابتدا مدل را دانلود کنید.');
      return;
    }

    setState(() {
      _busy = true;
      _transcribing = true;
      _progress = 0;
      _result = '';
    });
    _startTicker();

    try {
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
      final elapsed = _clock.elapsedMilliseconds / 1000;

      final buffer = StringBuffer();
      for (final s in result?.transcription.segments ?? []) {
        buffer.writeln(
          '${_fmt(s.fromTs)} --> ${_fmt(s.toTs)}\n${s.text.trim()}\n',
        );
      }
      final factor = _audioSeconds > 0 ? elapsed / _audioSeconds : 0;
      final text = buffer.isEmpty
          ? (result?.transcription.text ?? '')
          : buffer.toString();

      _finish(
        'تبدیل به متن تمام شد.\n'
        'زمان پردازش: ${elapsed.toStringAsFixed(1)} ثانیه\n'
        'نسبت به مدت صدا: ${factor.toStringAsFixed(2)} برابر',
      );
      if (mounted) setState(() => _result = text);
    } catch (e) {
      _finish('خطا: $e');
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    final ms = (d.inMilliseconds % 1000).toString().padLeft(3, '0');
    return '$m:$s.$ms';
  }

  String get _shownStatus {
    final secs = _clock.elapsed.inSeconds;
    if (_downloading) {
      if (_receivedBytes == 0) {
        return 'در حال اتصال به سرور...\n$secs ثانیه گذشته\n'
            '(اگر بعد از ۲۰ ثانیه پیام خطا نیامد، منتظر بمانید یا VPN را چک کنید)';
      }
      final mb = (_receivedBytes / 1048576).toStringAsFixed(0);
      return 'در حال دانلود مدل...\n'
          '$mb مگابایت از حدود ۴۶۶ مگابایت\n'
          '$secs ثانیه گذشته';
    }
    if (_transcribing) {
      return 'در حال تبدیل صدا به متن...\n$secs ثانیه گذشته';
    }
    return _status;
  }

  double? get _barValue {
    if (_downloading && _receivedBytes > 0) {
      return (_receivedBytes / _modelApproxBytes).clamp(0.0, 1.0).toDouble();
    }
    if (_transcribing && _progress > 0) return _progress / 100;
    return null;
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
              label: const Text('۱. انتخاب ویدیو'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _urlController,
              enabled: !_busy,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(
                labelText: 'آدرس فایل مدل',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: _busy ? null : _downloadModel,
              icon: const Icon(Icons.download),
              label: const Text('۲. دانلود مدل (حدود ۴۶۶ مگابایت)'),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: (_busy || _wavPath == null) ? null : _transcribe,
              icon: const Icon(Icons.subtitles),
              label: const Text('۳. تبدیل به متن (Whisper)'),
            ),
            const SizedBox(height: 16),
            if (_busy) LinearProgressIndicator(value: _barValue),
            const SizedBox(height: 16),
            SelectableText(_shownStatus),
            const SizedBox(height: 16),
            SelectableText(_result),
          ],
        ),
      ),
    );
  }
}