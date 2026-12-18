import pathlib, sys

out = {}
def get(p):
    return out.get(p) or pathlib.Path(p).read_text()

def rep(p, old, new):
    t = get(p)
    if t.count(old) != 1:
        sys.exit('STOP %s: %r' % (p, old[:50]))
    out[p] = t.replace(old, new)

def cut(p, start, end, new):
    t = get(p)
    a = t.find(start)
    b = t.find(end, a) if a >= 0 else -1
    if a < 0 or b < 0:
        sys.exit('STOP %s: %r' % (p, start[:50]))
    out[p] = t[:a] + new + t[b:]

t = 'lib/sticker_tab.dart'
rep(t, "import 'sticker_actions.dart';", "import 'logo_sticker.dart';\nimport 'sticker_actions.dart';")
rep(t, "                    label: const Text('تصویر'),\n                  ),\n", """                    label: const Text('تصویر'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () => addLogoSticker(store, total),
                    onLongPress: () =>
                        addLogoSticker(store, total, change: true),
                    icon: const Icon(Icons.branding_watermark),
                    label: const Text('لوگو'),
                  ),
""")

p = 'lib/project_io.dart'
rep(p, "import 'models.dart';", "import 'frame_presets.dart';\nimport 'models.dart';")
rep(p, "    'trim': {'s': p.trimStartMs, 'e': p.trimEndMs},\n",
       "    'trim': {'s': p.trimStartMs, 'e': p.trimEndMs},\n    'frame': videoFrame.value,\n    'pad': videoPad.value,\n")
rep(p, "  p.trimEndMs = (trim?['e'] as num?)?.toInt();\n",
       "  p.trimEndMs = (trim?['e'] as num?)?.toInt();\n  videoFrame.value = (m['frame'] as num?)?.toDouble();\n  videoPad.value = m['pad'] as bool? ?? false;\n")

s = 'lib/pipeline_setup.dart'
rep(s, "import 'error_log.dart';", "import 'error_log.dart';\nimport 'frame_presets.dart';")
rep(s, "      await applyDefaultStyle(style);\n", "      await applyDefaultStyle(style);\n      videoFrame.value = null;\n      videoPad.value = false;\n")

d = 'docs/VIDEOSUB_DOCS.md'
rep(d, "## ۱. هدف", """## ۰.۱ وضعیت فعلی (معتبر؛ آخرین به‌روزرسانی: VS29)

اگر این بخش با بخش‌های قدیمی‌تر فرق داشت، این معتبر است.

- صفحه‌ها: ویدیو، عکس، تنظیمات (نوار پایین). پنج تم و فونت وزیرمتن.
- ویدیو: زیرنویس با Whisper (آفلاین) یا Groq (آنلاین)، ویرایش، استایل (کلی و جدا برای هر زیرنویس)، انیمیشن ورود، کشیدن زیرنویس در همه‌ی جهت‌ها، استیکر (اموجی، تصویر، لوگو)، متن آزاد با رنگ و فونت (دو ضربه برای ویرایش)، برش، حذف نویز، ترجمه، واژه‌نامه، SRT، ذخیره‌ی پروژه و ذخیره‌ی خودکار، برگرداندن تغییر.
- اندازه‌ی خروجی عکس و ویدیو: اصلی، استوری ۹:۱۶، پست ۴:۵، ۳:۴، ۱:۱، افقی ۱.۹۱ و ۱۶:۹. ویدیو با برش یا حاشیه‌ی سیاه؛ اندازه داخل پروژه ذخیره می‌شود.
- خروجی ویدیو: ارسال به برنامه‌ها، ذخیره در گالری، اجرا در سرویس پیش‌زمینه.
- عکس: چند اسلاید، کپشن با کشیدن، چرخش و اندازه با دو انگشت، قالب‌ها، استیکر اموجی و گالری، لوگو برای همه‌ی اسلایدها، فیلتر، ذخیره‌ی گروهی و ارسال، ذخیره‌ی خودکار پیش‌نویس.
- فونت دلخواه (ttf و otf) از تنظیمات؛ استایل پیش‌فرض و گزارش خطا داخل اپ.
- محدودیت‌ها: لوگو و کپشن عکس در فایل پروژه‌ی ویدیو نیستند؛ کلید Groq رمزنگاری‌نشده است؛ پیش‌نویس عکس یکی است.
- کارهای باز: ذخیره‌ی امن کلید Groq، انکودر libx264 (پرریسک)، ترجمه‌ی آفلاین، خروجی چند اندازه با یک بار ساخت، صف خروجی، چند پیش‌نویس عکس.

## ۱. هدف""")
cut(d, "## ۷. کارهای باز", "## ۸.", "## ۷. کارهای باز\\n\\nبه بخش ۰.۱ نگاه کن؛ فهرست بالا فقط تاریخی است.\\n\\n".replace("\\n", "\n"))
cut(d, "## ۲۲. فهرست کارهای باز (مرجع)", "## ۲۳.", "")
cut(d, "## وضعیت بعد از VS25", "## ۲۶.", "")
d_text = get(d)
d_text = d_text.replace("## ۹. وضعیت فعلی (گام ۱۰: زیرنویس روی ویدیو)", "## ۹. گام ۱۰: زیرنویس روی ویدیو (و روش کار)")
out[d] = d_text.rstrip('\n') + "\n\n## ۲۹. گام ۲۹ (VS29)\n\n- لوگو برای ویدیو (logo_sticker.dart؛ نگه‌داشتن دکمه برای لوگوی جدید)، ذخیره‌ی اندازه‌ی ویدیو در پروژه، بازنشانی اندازه با ویدیوی جدید، یکپارچه‌شدن وضعیت در بخش ۰.۱.\n"

for path, text in out.items():
    pathlib.Path(path).write_text(text)
print('OK')
