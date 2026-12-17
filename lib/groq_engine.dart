import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'models.dart';
import 'segment_splitter.dart';

class GroqEngine implements SpeechEngine {
  GroqEngine({this.lang = 'fa'});

  static const String _url =
      'https://api.groq.com/openai/v1/audio/transcriptions';
  static const String _model = 'whisper-large-v3';

  final String lang;
  String apiKey = '';
  String prompt = '';

  @override
  String get name => 'Groq Whisper large-v3 (آنلاین)';

  @override
  int get maxChunkSeconds => 120;

  @override
  Future<void> prepare() async {
    if (apiKey.trim().isEmpty) {
      throw const EngineException('کلید Groq را وارد و ذخیره کنید.');
    }
  }

  @override
  Future<List<SubtitleSegment>> transcribe(String wav, Duration offset) async {
    for (var attempt = 1; attempt <= 3; attempt++) {
      final res = await _send(wav);
      if (res.statusCode == 200) return _parse(res.bodyBytes, offset);
      if (res.statusCode == 429 && attempt < 3) {
        final wait = int.tryParse(res.headers['retry-after'] ?? '') ?? 15;
        await Future<void>.delayed(Duration(seconds: wait.clamp(1, 60)));
        continue;
      }
      throw EngineException(_explain(res));
    }
    throw const EngineException('سقف استفاده‌ی رایگان Groq پر شده است.');
  }

  Future<http.Response> _send(String wav) async {
    final boundary = 'videosub${DateTime.now().microsecondsSinceEpoch}';
    final body = BytesBuilder();
    void field(String name, String value) {
      body.add(
        utf8.encode(
          '--$boundary\r\nContent-Disposition: form-data; name="$name"'
          '\r\n\r\n$value\r\n',
        ),
      );
    }

    field('model', _model);
    field('language', lang);
    field('response_format', 'verbose_json');
    field('temperature', '0');
    if (prompt.isNotEmpty) field('prompt', prompt);
    field('timestamp_granularities[]', 'segment');
    field('timestamp_granularities[]', 'word');
    body.add(
      utf8.encode(
        '--$boundary\r\nContent-Disposition: form-data; name="file"; '
        'filename="audio.wav"\r\nContent-Type: audio/wav\r\n\r\n',
      ),
    );
    body.add(await File(wav).readAsBytes());
    body.add(utf8.encode('\r\n--$boundary--\r\n'));

    try {
      return await http
          .post(
            Uri.parse(_url),
            headers: {
              'Authorization': 'Bearer ${apiKey.trim()}',
              'Content-Type': 'multipart/form-data; boundary=$boundary',
            },
            body: body.takeBytes(),
          )
          .timeout(const Duration(seconds: 120));
    } on TimeoutException {
      throw const EngineException(
        'پاسخی از Groq نرسید (مهلت تمام شد). اینترنت یا VPN را چک کنید.',
      );
    } catch (e) {
      throw EngineException('اتصال به Groq ممکن نشد: $e');
    }
  }

  List<SubtitleSegment> _parse(List<int> bytes, Duration offset) {
    final data = json.decode(utf8.decode(bytes)) as Map<String, dynamic>;
    final words = <WordTiming>[];
    for (final w in (data['words'] as List<dynamic>? ?? [])) {
      final m = w as Map<String, dynamic>;
      final t = (m['word'] as String? ?? '').trim();
      if (t.isEmpty) continue;
      words.add(
        WordTiming(t, offset + _secs(m['start']), offset + _secs(m['end'])),
      );
    }

    final out = <SubtitleSegment>[];
    var wi = 0;
    for (final s in (data['segments'] as List<dynamic>? ?? [])) {
      final m = s as Map<String, dynamic>;
      final start = offset + _secs(m['start']);
      final end = offset + _secs(m['end']);
      final mine = <WordTiming>[];
      while (wi < words.length &&
          words[wi].start < end - const Duration(milliseconds: 30)) {
        mine.add(words[wi]);
        wi++;
      }
      final text = (m['text'] as String? ?? '').trim();
      final noSpeech = (m['no_speech_prob'] as num?)?.toDouble() ?? 0;
      if (text.isEmpty || noSpeech > 0.6) continue;
      out.addAll(splitLong(SubtitleSegment(start, end, text, mine)));
    }
    return out;
  }

  Duration _secs(Object? v) =>
      Duration(milliseconds: (((v as num?) ?? 0) * 1000).round());

  String _explain(http.Response res) {
    switch (res.statusCode) {
      case 401:
        return 'کلید Groq اشتباه یا منقضی است.';
      case 403:
        return 'دسترسی به Groq رد شد (احتمالاً نیاز به VPN یا محدودیت منطقه).';
      case 413:
        return 'فایل صوتی برای Groq بیش از حد بزرگ است.';
      case 429:
        return 'سقف استفاده‌ی رایگان Groq پر شده است. کمی بعد دوباره امتحان کنید.';
      default:
        final body = utf8.decode(res.bodyBytes, allowMalformed: true);
        final cut = body.length > 300 ? body.substring(0, 300) : body;
        return 'خطای Groq (${res.statusCode}): $cut';
    }
  }

  @override
  Future<void> release() async {}
}
