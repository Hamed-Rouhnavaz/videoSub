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
    b = t.find(end, a)
    if a < 0 or b < 0:
        sys.exit('STOP %s: %r' % (p, start[:50]))
    out[p] = t[:a] + new + t[b:]

# drag the subtitle up and down
rep('lib/subtitle_overlay.dart',
    "child: GestureDetector(onTap: onTap, child: content),",
    """child: GestureDetector(
                onTap: onTap,
                onVerticalDragUpdate: (d) => style.update(() {
                  style.bottomFraction =
                      (style.bottomFraction - d.delta.dy / c.maxHeight)
                          .clamp(0.02, 0.8);
                }),
                child: content,
              ),""")

# same look for text stickers in preview and export
v = 'lib/sticker_view.dart'
rep(v, "import 'sticker_item.dart';", """import 'sticker_item.dart';
import 'text_direction.dart';

const TextStyle kStickerTextStyle = TextStyle(
  fontSize: 100,
  color: Colors.white,
  fontFamily: 'Vazirmatn',
  shadows: [Shadow(blurRadius: 8), Shadow(offset: Offset(3, 3))],
);""")
rep(v, "child: Text(item.emoji ?? '', style: const TextStyle(fontSize: 100)),",
    """child: Text(
          item.emoji ?? '',
          textDirection: textDirectionFor(item.emoji ?? ''),
          style: kStickerTextStyle,
        ),""")

o = 'lib/overlay_painter.dart'
rep(o, "import 'sticker_item.dart';", "import 'sticker_item.dart';\nimport 'sticker_view.dart';")
cut(o, "      text: TextSpan(\n        text: s.emoji ?? '',", "    )..layout();",
    """      text: TextSpan(text: s.emoji ?? '', style: kStickerTextStyle),
      textDirection: textDirectionFor(s.emoji ?? ''),
""")

rep('lib/video_with_subtitles.dart', "size.height * 0.45;", "size.height * 0.4;")

# bottom toolbar and free text
f = 'lib/player_page.dart'
rep(f, "import 'sticker_tab.dart';", "import 'sticker_tab.dart';\nimport 'sticker_item.dart';")
rep(f, "  void _onMenu(String v) {", """  Future<void> _addText() async {
    await _vc.pause();
    if (!mounted) return;
    var value = '';
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('متن روی ویدیو'),
        content: TextFormField(
          autofocus: true,
          onChanged: (v) => value = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(value.trim()),
            child: const Text('افزودن'),
          ),
        ],
      ),
    );
    if (text == null || text.isEmpty || !mounted) return;
    final start = _pos.value;
    var end = start + const Duration(seconds: 3);
    if (end > _vc.value.duration) end = _vc.value.duration;
    widget.pipeline.stickers.add(
      StickerItem(
        emoji: text,
        start: start,
        end: end,
        size: 0.7,
        cy: 0.25,
      ),
    );
  }

  Future<void> _openTiming() async {
    final v = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in const [
              ('shift', 'جابه‌جایی همه‌ی زمان‌ها'),
              ('fix', 'رفع هم‌پوشانی'),
              ('trim', 'برش ویدیو'),
            ])
              ListTile(
                title: Text(item.$2),
                onTap: () => Navigator.of(context).pop(item.$1),
              ),
          ],
        ),
      ),
    );
    if (v != null && mounted) _onMenu(v);
  }

  Widget _tool(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon),
              Text(label, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  void _onMenu(String v) {""")
cut(f, "          IconButton(\n            onPressed: () => showFramePicker", "          PopupMenuButton<String>(", "")
cut(f, "              PopupMenuItem(\n                value: 'shift',", "              PopupMenuItem(value: 'find'", "")
rep(f, "      body: _error != null\n", """      bottomNavigationBar: !_ready
          ? null
          : Material(
              elevation: 8,
              child: SafeArea(
                child: Row(
                  children: [
                    _tool(Icons.palette, 'استایل', _openStyle),
                    _tool(Icons.title, 'متن', _addText),
                    _tool(
                      Icons.aspect_ratio,
                      'اندازه',
                      () => showFramePicker(context),
                    ),
                    _tool(Icons.timer, 'زمان‌بندی', _openTiming),
                    _tool(Icons.movie_creation, 'خروجی', _export),
                  ],
                ),
              ),
            ),
      body: _error != null
""")

for p, t in out.items():
    pathlib.Path(p).write_text(t)
d = list(pathlib.Path('.').rglob('VIDEOSUB_DOCS.md'))
if d:
    d[0].write_text(d[0].read_text() + "\n## ۲۶. گام ۲۶ (VS26)\n\n- امکانات: نوار دکمه‌ی پایین در صفحه‌ی ویرایش، کشیدن عمودی زیرنویس، متن آزاد روی ویدیو (به شکل استیکر متنی).\n- باز: کتابخانه‌ی استیکر، ذخیره‌ی پروژه‌ی عکس، رنگ و ویرایش متن آزاد، ذخیره‌ی اندازه در پروژه، ذخیره‌ی امن کلید، libx264.\n")
print('OK')
