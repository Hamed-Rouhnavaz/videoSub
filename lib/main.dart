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

  final WhisperController _whisper = WhisperController();
  final Stopwatch _clock = Stopwatch();
  Timer? _ticker;

  bool _busy = false;
  bool _downloading = false;
  bool _transcribing = false;
  bool _importing = false;
  String? _wavPath;
  double _audioSeconds = 0;
  double _progress = 0;
  int _dirBytes = 0;
  String _status = 'یک ویدیو انتخاب کنید تا صدای آن به WAV تبدیل شود.';
  String _result = '';

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startTicker() {
    _clock
      ..reset()
      ..start();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (_downloading) _dirBytes = await _modelDirBytes();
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
      _importing = false;
      _status = text;
    });
  }

  Future<int> _modelDirBytes() async {
    try {
      final dir = Directory(await WhisperController.getModelDir());
      if (!await dir.exists()) return 0;
      var total = 0;
      await for (final e in dir.list()) {
        if (e is File) total += await e.length();
      }
      return total;
    } catch (_) {
      return 0;
    }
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
          'اگر مدل آماده است، تبدیل به متن را بزنید؛ وگرنه اول مدل را دانلود یا وارد کنید.',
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
    setState(() {
      _busy = true;
      _downloading = true;
      _dirBytes = 0;
      _result = '';
    });
    _startTicker();

    try {
      final f = File(await _whisper.getPath(WhisperModel.small));
      if (await f.exists() && await f.length() < _modelMinBytes) {
        await f.delete();
      }
      if (!await _modelReady()) {
        await _whisper.downloadModel(WhisperModel.small);
      }
      final ok = await _modelReady();
      _finish(
        ok
            ? 'مدل آماده است.'
            : 'دانلود ناقص ماند. دوباره امتحان کنید یا فایل مدل را از حافظه وارد کنید.',
      );
    } catch (e) {
      _finish('خطا در دانلود مدل: $e');
    }
  }

  Future<void> _importModel() async {
    setState(() {
      _busy = true;
      _importing = true;
      _result = '';
    });
    _startTicker();

    try {
      final picked = await openFile();
      if (picked == null) {
        _finish('فایلی انتخاب نشد.');
        return;
      }

      final dest = await _whisper.getPath(WhisperModel.small);
      await File(dest).parent.create(recursive: true);

      final src = File(picked.path);
      final isCacheCopy = picked.path.contains('/cache/');
      if (isCacheCopy) {
        try {
          await src.rename(dest);
        } catch (_) {
          await src.copy(dest);
          await src.delete();
        }
      } else {
        await src.copy(dest);
      }

      final ok = await _modelReady();
      _finish(
        ok
            ? 'مدل از فایل وارد شد و آماده است.'
            : 'فایل انتخاب‌شده کوچک‌تر از مدل small است (احتمالاً فایل اشتباه یا ناقص).',
      );
    } catch (e) {
      _finish('خطا در وارد کردن مدل: $e');
    }
  }

  Future<void> _transcribe() async {
    final wav = _wavPath;
    if (wav == null) return;

    if (!await _modelReady()) {
      _finish('مدل هنوز آماده نیست. ابتدا مدل را دانلود یا وارد کنید.');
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
    if (_importing) {
      return 'در حال انتخاب و آماده‌سازی فایل مدل...\n'
          '$secs ثانیه گذشته\n'
          'بعد از انتخاب فایل، کپی فایل بزرگ ممکن است تا چند دقیقه طول بکشد. اپ را نبندید.';
    }
    if (_downloading) {
      final mb = (_dirBytes / 1048576).toStringAsFixed(0);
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
    if (_downloading) {
      return (_dirBytes / _modelApproxBytes).clamp(0.0, 1.0).toDouble();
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
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : _importModel,
              child: const Text('وارد کردن فایل مدل از حافظه'),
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