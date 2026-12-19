import pathlib, sys

out = {}
def get(p):
    return out.get(p) or pathlib.Path(p).read_text()

def rep(p, old, new):
    t = get(p)
    if t.count(old) != 1:
        sys.exit('STOP %s: %r' % (p, old[:50]))
    out[p] = t.replace(old, new)

def between(p, start, end, new):
    t = get(p)
    if t.count(start) != 1 or t.count(end) != 1:
        sys.exit('STOP %s: %r' % (p, start[:50]))
    a = t.index(start)
    b = t.index(end)
    if b < a:
        sys.exit('STOP order %s' % p)
    out[p] = t[:a] + new + t[b:]

f = 'lib/story_tools.dart'
if 'class AiImage' in get(f):
    sys.exit('already applied')

rep(f, "  const BgSpec(this.name, this.colors, {this.radial = false});\n\n  final String name;\n  final List<Color> colors;\n  final bool radial;\n",
    "  const BgSpec(\n    this.name,\n    this.colors, {\n    this.radial = false,\n    this.solid = false,\n  });\n\n  final String name;\n  final List<Color> colors;\n  final bool radial;\n  final bool solid;\n")
rep(f, "const List<BgSpec> kBackgrounds = [\n",
    "const List<BgSpec> kBackgrounds = [\n  BgSpec('سفید', [Colors.white, Colors.white], solid: true),\n  BgSpec('مشکی ساده', [Color(0xFF000000), Color(0xFF000000)], solid: true),\n  BgSpec('خاکستری', [Color(0xFFE0E0E0), Color(0xFFE0E0E0)], solid: true),\n  BgSpec('کرم ساده', [Color(0xFFFFF4E6), Color(0xFFFFF4E6)], solid: true),\n")
rep(f, "  for (var i = 0; i < 12; i++) {\n", "  for (var i = 0; i < (spec.solid ? 0 : 12); i++) {\n")

between(f, "Future<String> _toEnglish(String text) async {", "/// Makes an image with the best engine", r"""const List<String> _kPromptModels = [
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

""")
rep(f, "Future<(File, String)> generateAiImage(String prompt, double ratio) async {", "Future<AiImage> generateAiImage(String prompt, double ratio) async {")
rep(f, "  final made = await makeImage(\n    '$english, no text, no letters, no watermark',\n    w,\n    h,\n  );\n", "  final made = await makeImage(english, w, h);\n")
rep(f, "  return (f, made.engine);", "  return AiImage(f, made.engine, english);")
rep(f, "  String _engine = '';\n", "  String _engine = '';\n  String _english = '';\n")
rep(f, "      final (f, engine) = await generateAiImage(_prompt, widget.ratio);\n      if (mounted) {\n        setState(() {\n          _result = f;\n          _engine = engine;\n        });\n      }\n",
    "      final r = await generateAiImage(_prompt, widget.ratio);\n      if (mounted) {\n        setState(() {\n          _result = r.file;\n          _engine = r.engine;\n          _english = r.prompt;\n        });\n      }\n")
rep(f, "              if (result != null && _engine.isNotEmpty)\n                Text(\n                  'ساخته‌شده با $_engine',\n                  style: const TextStyle(fontSize: 12),\n                ),\n",
    "              if (result != null && _engine.isNotEmpty) ...[\n                Text(\n                  'ساخته‌شده با $_engine',\n                  style: const TextStyle(fontSize: 12),\n                ),\n                Text(\n                  _english,\n                  textDirection: TextDirection.ltr,\n                  style: const TextStyle(fontSize: 11),\n                ),\n              ],\n")

d = 'docs/VIDEOSUB_DOCS.md'
out[d] = get(d).rstrip('\n') + """

## ۳۲. گام ۳۲ (VS32): اصلاح ترجمه‌ی پرامپت عکس

- علت عکس نامربوط (مسجد برای «بک‌گراند سفید»): مدل llama-3.3-70b-versatile در Groq از ۱۶ اوت ۲۰۲۶ برای حساب‌های رایگان بسته شده و _toEnglish در story_tools.dart در خطا بی‌صدا متن فارسی را به موتور عکس می‌داد. حالا _toEnglish مدل‌های openai/gpt-oss-120b و openai/gpt-oss-20b را به ترتیب امتحان می‌کند و اگر ترجمه نشد پیام خطای واضح می‌دهد؛ هیچ‌وقت متن فارسی به موتور عکس نمی‌رود. هر جای دیگر که نام مدل Groq ثابت است باید با فهرست مدل‌های زنده هماهنگ بماند (translator.dart همین کار را می‌کند).
- پرامپت انگلیسی زیر عکس نشان داده می‌شود (AiImage.prompt). عبارت منفی no text و ... حذف شد چون FLUX کلمه‌ی منفی را نمی‌فهمد.
- چهار پس‌زمینه‌ی تخت (سفید، مشکی ساده، خاکستری، کرم ساده) به فهرست پس‌زمینه‌ها اضافه شد (BgSpec.solid).
"""
for p, t in out.items():
    pathlib.Path(p).write_text(t)
print('OK')
