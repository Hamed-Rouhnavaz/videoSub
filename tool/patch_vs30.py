import pathlib, sys

out = {}
def get(p):
    return out.get(p) or pathlib.Path(p).read_text()

def rep(p, old, new):
    t = get(p)
    if t.count(old) != 1:
        sys.exit('STOP %s: %r' % (p, old[:50]))
    out[p] = t.replace(old, new)

f = 'lib/photo_page.dart'
rep(f, "import 'error_log.dart';", "import 'error_log.dart';\nimport 'story_tools.dart';")
rep(f, "  Future<void> _pick() async {", """  Future<void> _addFile(File f) async {
    final image = await decodeImageFromList(await f.readAsBytes());
    final size = Size(image.width.toDouble(), image.height.toDouble());
    image.dispose();
    if (!mounted) return;
    _s(() {
      _slides.add(_Slide(f.path, size));
      _cur = _slides.length - 1;
      _sel = null;
    });
  }

  Future<void> _background() async {
    final f = await showBackgroundSheet(context, _ratio ?? 9 / 16);
    if (f != null) await _addFile(f);
  }

  Future<void> _ai() async {
    final f = await showAiSheet(context, _ratio ?? 9 / 16);
    if (f != null) await _addFile(f);
  }

  Future<void> _pick() async {""")
rep(f, "                    _btn(Icons.title, 'متن', _addText),\n",
    "                    _btn(Icons.wallpaper, 'پس‌زمینه', _background),\n"
    "                    _btn(Icons.auto_awesome, 'هوش مصنوعی', _ai),\n"
    "                    _btn(Icons.title, 'متن', _addText),\n")

d = 'docs/VIDEOSUB_DOCS.md'
if "- فونت دلخواه (ttf و otf) از تنظیمات؛" in get(d):
    rep(d, "- فونت دلخواه (ttf و otf) از تنظیمات؛", "- پس‌زمینه‌ی آماده و ساخت عکس با هوش مصنوعی در صفحه‌ی عکس (story_tools.dart؛ سرویس Pollinations بدون کلید، ممکن است محدود یا قطع شود؛ برای پرامپت فارسی از کلید Groq برای ترجمه استفاده می‌شود).\n- فونت دلخواه (ttf و otf) از تنظیمات؛")
out[d] = get(d).rstrip('\n') + "\n\n## ۳۰. گام ۳۰ (VS30)\n\n- پس‌زمینه‌های آماده (۱۴ طرح، به اندازه‌ی انتخاب‌شده) و ساخت عکس با هوش مصنوعی؛ هر دو یک اسلاید تازه می‌سازند و بقیه‌ی کار مثل عکس معمولی است.\n"
for p, t in out.items():
    pathlib.Path(p).write_text(t)
print('OK')
