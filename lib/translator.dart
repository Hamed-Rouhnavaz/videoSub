import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import 'models.dart';
import 'word_display.dart';

class TargetLanguage {
  const TargetLanguage(this.english, this.label);

  final String english;
  final String label;
}

const List<TargetLanguage> kLanguages = [
  TargetLanguage('English', 'انگلیسی'),
  TargetLanguage('Persian (Farsi)', 'فارسی'),
  TargetLanguage('Arabic', 'عربی'),
  TargetLanguage('Turkish', 'ترکی استانبولی'),
  TargetLanguage('French', 'فرانسوی'),
  TargetLanguage('German', 'آلمانی'),
  TargetLanguage('Spanish', 'اسپانیایی'),
  TargetLanguage('Russian', 'روسی'),
];

const String _url = 'https://api.groq.com/openai/v1/chat/completions';
const List<String> _models = [
  'openai/gpt-oss-120b',
  'llama-3.3-70b-versatile',
  'openai/gpt-oss-20b',
];

class _Translator {
  _Translator(this.apiKey, this.target);

  final String apiKey;
  final String target;
  int _model = 0;

  Future<List<String>> batch(List<String> lines) async {
    for (var attempt = 0; attempt < 6; attempt++) {
      final res = await _post(lines);
      if (res.statusCode == 200) {
        final parsed = _parse(res.bodyBytes, lines.length);
        if (parsed != null) return parsed;
        continue;
      }
      if (res.statusCode == 429) {
        final wait = int.tryParse(res.headers['retry-after'] ?? '') ?? 15;
        await Future<void>.delayed(Duration(seconds: wait.clamp(1, 60)));
        continue;
      }
      final modelProblem =
          res.statusCode == 400 ||
          res.statusCode == 403 ||
          res.statusCode == 404;
      if (modelProblem && _model < _models.length - 1) {
        _model++;
        continue;
      }
      throw EngineException(_explain(res));
    }
    throw const EngineException(
      'ترجمه ناموفق بود (پاسخ نامعتبر یا سقف رایگان). کمی بعد دوباره امتحان کنید.',
    );
  }

  Future<http.Response> _post(List<String> lines) async {
    final model = _models[_model];
    final body = <String, dynamic>{
      'model': model,
      'temperature': 0.2,
      'messages': [
        {
          'role': 'system',
          'content':
              'You are a professional subtitle translator. Keep each '
              'line short and natural. Never merge or split lines.',
        },
        {
          'role': 'user',
          'content':
              'Translate each of these subtitle lines into $target. '
              'Return ONLY a JSON array with exactly ${lines.length} strings, '
              'in the same order, and no other text.\n${json.encode(lines)}',
        },
      ],
      if (model.startsWith('openai/gpt-oss')) 'reasoning_effort': 'low',
    };
    try {
      return await http
          .post(
            Uri.parse(_url),
            headers: {
              'Authorization': 'Bearer ${apiKey.trim()}',
              'Content-Type': 'application/json; charset=utf-8',
            },
            body: utf8.encode(json.encode(body)),
          )
          .timeout(const Duration(seconds: 90));
    } on TimeoutException {
      throw const EngineException(
        'پاسخی از Groq نرسید. اینترنت یا VPN را چک کنید.',
      );
    } catch (e) {
      throw EngineException('اتصال به Groq ممکن نشد: $e');
    }
  }

  List<String>? _parse(List<int> bytes, int expected) {
    try {
      final data = json.decode(utf8.decode(bytes)) as Map<String, dynamic>;
      final choice =
          (data['choices'] as List<dynamic>).first as Map<String, dynamic>;
      final message = choice['message'] as Map<String, dynamic>;
      final content = message['content'] as String;
      final a = content.indexOf('[');
      final b = content.lastIndexOf(']');
      if (a < 0 || b <= a) return null;
      final list = json.decode(content.substring(a, b + 1)) as List<dynamic>;
      if (list.length != expected) return null;
      return [for (final x in list) '$x'.trim()];
    } catch (_) {
      return null;
    }
  }

  String _explain(http.Response res) {
    switch (res.statusCode) {
      case 401:
        return 'کلید Groq اشتباه یا منقضی است.';
      case 413:
        return 'متن برای ترجمه بیش از حد بزرگ است.';
      default:
        final body = utf8.decode(res.bodyBytes, allowMalformed: true);
        final cut = body.length > 300 ? body.substring(0, 300) : body;
        return 'خطای ترجمه (${res.statusCode}): $cut';
    }
  }
}

/// Translates every subtitle into [target] and returns how many were done.
/// The first text of each subtitle is kept in [SubtitleSegment.original].
Future<int> translateSegments(
  List<SubtitleSegment> segs,
  String target,
  String apiKey,
  void Function(double) onProgress,
) async {
  if (apiKey.trim().isEmpty) {
    throw const EngineException(
      'برای ترجمه کلید Groq لازم است. آن را در صفحه‌ی اصلی ذخیره کنید.',
    );
  }
  final sources = [for (final s in segs) s.original ?? s.text];
  final translator = _Translator(apiKey, target);
  final out = <String>[];
  for (var i = 0; i < sources.length; i += 20) {
    final end = math.min(i + 20, sources.length);
    out.addAll(await translator.batch(sources.sublist(i, end)));
    onProgress(end / sources.length);
  }
  for (var i = 0; i < segs.length; i++) {
    final s = segs[i];
    s.original ??= s.text;
    s.originalWords ??= s.words;
    s.text = out[i];
    rebuildWords(s);
  }
  return segs.length;
}

/// Puts back the text each subtitle had before it was translated.
void restoreOriginals(List<SubtitleSegment> segs) {
  for (final s in segs) {
    final o = s.original;
    if (o == null) continue;
    s.text = o;
    final w = s.originalWords;
    if (w != null && w.isNotEmpty) {
      s.words = w;
    } else {
      rebuildWords(s);
    }
    s.original = null;
    s.originalWords = null;
  }
}
