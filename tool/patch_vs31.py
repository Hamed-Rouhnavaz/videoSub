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
if 'image_make.dart' in get(f):
    sys.exit('already applied')
rep(f, "import 'api_key_store.dart';", "import 'api_key_store.dart';\nimport 'image_make.dart';")
between(f, "/// Makes an image with the free Pollinations service", "Future<File?> showAiSheet", """/// Makes an image with the best engine available: Cloudflare FLUX when its
/// keys are saved, otherwise free Pollinations. Returns the file and engine.
Future<(File, String)> generateAiImage(String prompt, double ratio) async {
  final english = await _toEnglish(prompt.trim());
  int snap(double v) => (v / 8).round() * 8;
  final w = ratio <= 1 ? snap(1280 * ratio) : 1280;
  final h = ratio <= 1 ? 1280 : snap(1280 / ratio);
  final made = await makeImage(
    '$english, no text, no letters, no watermark',
    w,
    h,
  );
  final bytes = await cropToRatio(made.bytes, ratio);
  final dir = await _folder('ai_images');
  final ext = isPng(bytes) ? 'png' : 'jpg';
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final f = File('${dir.path}/ai_$stamp.$ext');
  await f.writeAsBytes(bytes);
  return (f, made.engine);
}

""")
rep(f, "  String _prompt = '';\n", "  String _prompt = '';\n  String _engine = '';\n")
rep(f, "      final f = await generateAiImage(_prompt, widget.ratio);\n      if (mounted) setState(() => _result = f);\n",
    "      final (f, engine) = await generateAiImage(_prompt, widget.ratio);\n      if (mounted) {\n        setState(() {\n          _result = f;\n          _engine = engine;\n        });\n      }\n")
rep(f, "                SizedBox(height: 260, child: Image.file(result)),\n",
    "                SizedBox(height: 260, child: Image.file(result)),\n              if (result != null && _engine.isNotEmpty)\n                Text(\n                  'ساخته‌شده با $_engine',\n                  style: const TextStyle(fontSize: 12),\n                ),\n")

s = 'lib/settings_tab.dart'
rep(s, "import 'glossary_page.dart';", "import 'glossary_page.dart';\nimport 'image_engine_panel.dart';")
rep(s, "          EnginePanel(p: p, url: url),\n          const Divider(height: 32),\n",
    "          EnginePanel(p: p, url: url),\n          const Divider(height: 32),\n          const Text('ساخت عکس با هوش مصنوعی'),\n          const ImageEnginePanel(),\n          const Divider(height: 32),\n")

d = 'docs/VIDEOSUB_DOCS.md'
rep(d, "آخرین به‌روزرسانی: VS29", "آخرین به‌روزرسانی: VS31")
rep(d, "سرویس Pollinations بدون کلید، ممکن است محدود یا قطع شود؛ برای پرامپت فارسی از کلید Groq برای ترجمه استفاده می‌شود)",
    "موتورهای عکس در image_engine.dart: Cloudflare FLUX با کلید رایگان کاربر و Pollinations بدون کلید به‌عنوان پشتیبان؛ برای پرامپت فارسی از کلید Groq برای ترجمه استفاده می‌شود)")
out[d] = get(d).rstrip('\n') + """

## ۳۱. گام ۳۱ (VS31): رابط ImageEngine و Cloudflare

- image_engine.dart رابط ImageEngine (نام و generate) و دو موتور دارد: PollinationsEngine (بدون کلید) و CloudflareEngine (مدل @cf/black-forest-labs/flux-1-schnell با Workers AI؛ سهمیه‌ی رایگان ۱۰٬۰۰۰ نورون در روز که ساعت ۰۰:۰۰ UTC بازنشانی می‌شود). خروجی FLUX مربع است.
- image_make.dart: CloudflareKeys (Account ID و توکن در shared_preferences با کلیدهای cf_account_id و cf_api_token، رمزنگاری‌نشده)، makeImage (اول Cloudflare اگر کلیدها هست، در خطا Pollinations) و cropToRatio (برش وسط تصویر به نسبت قاب).
- image_engine_panel.dart در تنظیمات: دو فیلد، ذخیره و آزمایش اتصال. پنجره‌ی هوش مصنوعی صفحه‌ی عکس نام موتور را نشان می‌دهد.
- کارهای بعدی: ذخیره‌ی امن کلیدها (Groq و Cloudflare)، حذف پس‌زمینه روی گوشی (ML Kit)، بررسی ویرایش عکس با flux-2-klein-9b.
"""
for p, t in out.items():
    pathlib.Path(p).write_text(t)
print('OK')
