import pathlib, sys

out = {}
def get(p):
    return out.get(p) or pathlib.Path('lib/' + p).read_text()

def rep(p, old, new):
    t = get(p)
    if t.count(old) != 1:
        sys.exit('STOP %s: %r' % (p, old[:50]))
    out[p] = t.replace(old, new)

rep('font_catalog.dart', "const List<FontChoice> kFonts", "final List<FontChoice> kFonts")
rep('main.dart', "import 'home_page.dart';", "import 'home_page.dart';\nimport 'user_fonts.dart';")
rep('main.dart', "await loadTheme();", "await loadTheme();\n  await loadUserFonts();")
rep('settings_tab.dart', "import 'pipeline.dart';", "import 'pipeline.dart';\nimport 'user_fonts.dart';")
rep('settings_tab.dart', "          ListTile(\n            leading: const Icon(Icons.bug_report),", """          ListTile(
            leading: const Icon(Icons.font_download),
            title: const Text('افزودن فونت (ttf یا otf)'),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                final name = await addUserFont();
                if (name != null) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('فونت $name اضافه شد.')),
                  );
                }
              } catch (e) {
                messenger.showSnackBar(SnackBar(content: Text('خطا: $e')));
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.bug_report),""")

for p, t in out.items():
    pathlib.Path('lib/' + p).write_text(t)
d = list(pathlib.Path('.').rglob('VIDEOSUB_DOCS.md'))
if d:
    d[0].write_text(d[0].read_text() + "\n## ۲۸. گام ۲۸ (VS28)\n\n- فونت دلخواه (user_fonts.dart، تنظیمات).\n- عکس: چند اسلاید، لوگو، فیلتر، قالب کپشن، استیکر، چرخش و اندازه با دو انگشت، ذخیره‌ی خودکار پیش‌نویس (photo_page.dart).\n- باز: لوگو و کتابخانه‌ی استیکر برای ویدیو، ذخیره‌ی اندازه‌ی ویدیو در پروژه، ذخیره‌ی امن کلید، libx264.\n")
print('OK')
