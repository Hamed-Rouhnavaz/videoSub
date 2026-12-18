import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'api_key_store.dart';

class BgSpec {
  const BgSpec(this.name, this.colors, {this.radial = false});

  final String name;
  final List<Color> colors;
  final bool radial;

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
  for (var i = 0; i < 12; i++) {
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

Future<String> _toEnglish(String text) async {
  if (!RegExp(r'[^\x00-\x7F]').hasMatch(text)) return text;
  final key = await ApiKeyStore.load();
  if (key.isEmpty) return text;
  try {
    final res = await http
        .post(
          Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
          headers: {
            'Authorization': 'Bearer $key',
            'Content-Type': 'application/json',
          },
          body: json.encode({
            'model': 'llama-3.3-70b-versatile',
            'temperature': 0.3,
            'messages': [
              {
                'role': 'system',
                'content': 'Turn the user text into one short English prompt for an image generator. Output only the prompt.',
              },
              {'role': 'user', 'content': text},
            ],
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) return text;
    final m = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return ((m['choices'] as List).first['message']['content'] as String)
        .trim();
  } catch (_) {
    return text;
  }
}

/// Makes an image with the free Pollinations service (no key needed).
Future<File> generateAiImage(String prompt, double ratio) async {
  final english = await _toEnglish(prompt.trim());
  int snap(double v) => (v / 8).round() * 8;
  final w = ratio <= 1 ? snap(1280 * ratio) : 1280;
  final h = ratio <= 1 ? 1280 : snap(1280 / ratio);
  final text = Uri.encodeComponent(
    '$english, no text, no letters, no watermark',
  );
  final seed = math.Random().nextInt(1 << 30);
  final url =
      'https://image.pollinations.ai/prompt/$text?width=$w&height=$h&nologo=true&seed=$seed';
  final res = await http
      .get(Uri.parse(url))
      .timeout(const Duration(seconds: 120));
  if (res.statusCode == 429) {
    throw Exception('درخواست زیاد است؛ حدود ۱۵ ثانیه بعد دوباره امتحان کن.');
  }
  final type = res.headers['content-type'] ?? '';
  if (res.statusCode != 200 || !type.startsWith('image')) {
    throw Exception('سرویس تصویر جواب درست نداد (کد ${res.statusCode}).');
  }
  final dir = await _folder('ai_images');
  final f = File('${dir.path}/ai_${DateTime.now().millisecondsSinceEpoch}.jpg');
  await f.writeAsBytes(res.bodyBytes);
  return f;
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
      final f = await generateAiImage(_prompt, widget.ratio);
      if (mounted) setState(() => _result = f);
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
