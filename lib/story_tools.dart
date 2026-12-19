import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'api_key_store.dart';
import 'image_make.dart';

class BgSpec {
  const BgSpec(
    this.name,
    this.colors, {
    this.radial = false,
    this.solid = false,
  });

  final String name;
  final List<Color> colors;
  final bool radial;
  final bool solid;

  Gradient get gradient => radial
      ? RadialGradient(
          center: const Alignment(0, -0.3),
          radius: 1.1,
          colors: colors,
        )
      : LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        );
}

const List<BgSpec> kBackgrounds = [
  BgSpec('سفید', [Colors.white, Colors.white], solid: true),
  BgSpec('مشکی ساده', [Color(0xFF000000), Color(0xFF000000)], solid: true),
  BgSpec('خاکستری', [Color(0xFFE0E0E0), Color(0xFFE0E0E0)], solid: true),
  BgSpec('کرم ساده', [Color(0xFFFFF4E6), Color(0xFFFFF4E6)], solid: true),
  BgSpec('غروب', [Color(0xFFFF9A8B), Color(0xFFFF6A88), Color(0xFFFF99AC)]),
  BgSpec('اقیانوس', [Color(0xFF2193B0), Color(0xFF6DD5ED)]),
  BgSpec('بنفش', [Color(0xFF4A00E0), Color(0xFF8E2DE2)]),
  BgSpec('نعنا', [Color(0xFF11998E), Color(0xFF38EF7D)]),
  BgSpec('طلایی', [Color(0xFFF7CE68), Color(0xFFFBAB7E)]),
  BgSpec('صورتی', [Color(0xFFFBC2EB), Color(0xFFA6C1EE)]),
  BgSpec('شب', [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)]),
  BgSpec('مشکی', [Color(0xFF000000), Color(0xFF434343)]),
  BgSpec('شرابی', [Color(0xFF642B73), Color(0xFFC6426E)]),
  BgSpec('آسمان', [Color(0xFF89F7FE), Color(0xFF66A6FF)]),
  BgSpec('کرم', [Color(0xFFFFF1EB), Color(0xFFACE0F9)]),
  BgSpec('جنگل', [Color(0xFF134E5E), Color(0xFF71B280)]),
  BgSpec('درخشش', [
    Color(0xFFFFFFFF),
    Color(0xFFFFC3E1),
    Color(0xFFB993FF),
  ], radial: true),
  BgSpec('رؤیا', [
    Color(0xFFFFE0F0),
    Color(0xFF9D7BFF),
    Color(0xFF2B1B5A),
  ], radial: true),
];

Future<Directory> _folder(String name) async {
  final base = await getApplicationDocumentsDirectory();
  return Directory('${base.path}/$name')..createSync(recursive: true);
}

/// Draws a soft gradient with light circles into a PNG file.
Future<File> renderBackground(BgSpec spec, double ratio) async {
  const w = 1080.0;
  final h = (w / ratio).roundToDouble();
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final rect = Rect.fromLTWH(0, 0, w, h);
  c.drawRect(rect, Paint()..shader = spec.gradient.createShader(rect));
  final r = math.Random(spec.name.hashCode);
  for (var i = 0; i < (spec.solid ? 0 : 12); i++) {
    c.drawCircle(
      Offset(r.nextDouble() * w, r.nextDouble() * h),
      40 + r.nextDouble() * 150,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.05 + r.nextDouble() * 0.08),
    );
  }
  final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  final dir = await _folder('backgrounds');
  final f = File('${dir.path}/bg_${DateTime.now().millisecondsSinceEpoch}.png');
  await f.writeAsBytes(data!.buffer.asUint8List());
  return f;
}

Future<File?> showBackgroundSheet(BuildContext context, double ratio) async {
  final spec = await showModalBottomSheet<BgSpec>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: GridView.count(
        shrinkWrap: true,
        crossAxisCount: 4,
        childAspectRatio: 0.6,
        padding: const EdgeInsets.all(12),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (final s in kBackgrounds)
            InkWell(
              onTap: () => Navigator.of(context).pop(s),
              child: Container(
                alignment: Alignment.bottomCenter,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  gradient: s.gradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  s.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    shadows: [Shadow(blurRadius: 4)],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
  return spec == null ? null : renderBackground(spec, ratio);
}

const List<String> _kPromptModels = [
  'openai/gpt-oss-120b',
  'openai/gpt-oss-20b',
];

const String _kPromptSystem =
    'You write prompts for an AI image generator. The user describes the '
    'image they want in Persian (sometimes English words written in Persian '
    'letters, for example "بک‌گراند" means background). Reply with ONE English '
    'prompt of 15 to 40 words: subject, style, colors, lighting, composition. '
    'If they only ask for a plain colored background, describe a plain flat '
    'solid color background with nothing on it. Output only the prompt.';

/// Turns the Persian description into an English prompt. Never returns
/// Persian text: if the translation fails, it throws a clear message.
Future<String> _toEnglish(String text) async {
  if (!RegExp(r'[^\x00-\x7F]').hasMatch(text)) return text;
  final key = await ApiKeyStore.load();
  if (key.isEmpty) {
    throw Exception(
      'برای توضیح فارسی، کلید Groq را در تنظیمات ذخیره کن (یا توضیح را انگلیسی بنویس).',
    );
  }
  var why = '';
  for (final model in _kPromptModels) {
    try {
      final res = await http
          .post(
            Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
            headers: {
              'Authorization': 'Bearer $key',
              'Content-Type': 'application/json',
            },
            body: json.encode({
              'model': model,
              'temperature': 0.4,
              'messages': [
                {'role': 'system', 'content': _kPromptSystem},
                {'role': 'user', 'content': text},
              ],
            }),
          )
          .timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) {
        why = 'کد ${res.statusCode}';
        continue;
      }
      final m = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final out = ((m['choices'] as List).first['message']['content'] as String)
          .trim();
      if (out.isNotEmpty) return out;
      why = 'جواب خالی';
    } catch (e) {
      why = e.toString();
    }
  }
  throw Exception(
    'ترجمه‌ی توضیح با Groq انجام نشد ($why). کلید و VPN را چک کن.',
  );
}

class AiImage {
  const AiImage(this.file, this.engine, this.prompt);

  final File file;
  final String engine;
  final String prompt;
}

/// Makes an image with the best engine available: Cloudflare FLUX when its
/// keys are saved, otherwise free Pollinations. Returns the file and engine.
Future<AiImage> generateAiImage(String prompt, double ratio) async {
  final english = await _toEnglish(prompt.trim());
  int snap(double v) => (v / 8).round() * 8;
  final w = ratio <= 1 ? snap(1280 * ratio) : 1280;
  final h = ratio <= 1 ? 1280 : snap(1280 / ratio);
  final made = await makeImage(english, w, h);
  final bytes = await cropToRatio(made.bytes, ratio);
  final dir = await _folder('ai_images');
  final ext = isPng(bytes) ? 'png' : 'jpg';
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final f = File('${dir.path}/ai_$stamp.$ext');
  await f.writeAsBytes(bytes);
  return AiImage(f, made.engine, english);
}

Future<File?> showAiSheet(BuildContext context, double ratio) {
  return showModalBottomSheet<File>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _AiSheet(ratio: ratio),
  );
}

class _AiSheet extends StatefulWidget {
  const _AiSheet({required this.ratio});

  final double ratio;

  @override
  State<_AiSheet> createState() => _AiSheetState();
}

class _AiSheetState extends State<_AiSheet> {
  String _prompt = '';
  String _engine = '';
  String _english = '';
  bool _busy = false;
  String? _error;
  File? _result;

  Future<void> _run() async {
    if (_prompt.trim().isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await generateAiImage(_prompt, widget.ratio);
      if (mounted) {
        setState(() {
          _result = r.file;
          _engine = r.engine;
          _english = r.prompt;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                autofocus: true,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'چی بسازم؟',
                  hintText: 'مثلاً: پس‌زمینه‌ی گل‌های صورتی و ظریف',
                ),
                onChanged: (v) => _prompt = v,
              ),
              const SizedBox(height: 12),
              if (result != null)
                SizedBox(height: 260, child: Image.file(result)),
              if (result != null && _engine.isNotEmpty) ...[
                Text(
                  'ساخته‌شده با $_engine',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  _english,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 11),
                ),
              ],
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : _run,
                      child: Text(result == null ? 'بساز' : 'دوباره'),
                    ),
                  ),
                  if (result != null) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop(result),
                        child: const Text('استفاده'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
