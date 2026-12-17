import pathlib, sys

out = {}
def get(p):
    return out.get(p) or pathlib.Path('lib/' + p).read_text()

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

s = 'subtitle_style.dart'
rep(s, "double bottomFraction = 0.06;", "double bottomFraction = 0.06;\n  double centerX = 0.5;")
rep(s, "..bottomFraction = bottomFraction;", "..bottomFraction = bottomFraction\n      ..centerX = centerX;")
rep(s, "    bottomFraction,\n", "    bottomFraction,\n    centerX,\n")

j = 'project_json.dart'
rep(j, "'bottom': s.bottomFraction,", "'bottom': s.bottomFraction,\n    'x': s.centerX,")
rep(j, "s.bottomFraction = (m['bottom']", "s.centerX = (m['x'] as num?)?.toDouble() ?? 0.5;\n  s.bottomFraction = (m['bottom']")
rep(j, "'rotation': k.rotation,", "'rotation': k.rotation,\n        'color': k.color,\n        'font': k.font,")
rep(j, "rotation: (m['rotation'] as num).toDouble(),", "rotation: (m['rotation'] as num).toDouble(),\n        color: m['color'] as int? ?? 0xFFFFFFFF,\n        font: m['font'] as String?,")

a = 'autosave.dart'
rep(a, "k.rotation,", "k.rotation,\n        k.color,\n        k.font,")
rep(a, "st.bottomFraction,", "st.bottomFraction,\n      st.centerX,")

rep('overlay_painter.dart', "_paintSubtitle(canvas, size, style, text, anim);",
    """canvas.save();
    canvas.translate(size.width * (style.centerX - 0.5), 0);
    _paintSubtitle(canvas, size, style, text, anim);
    canvas.restore();""")

i = 'sticker_item.dart'
rep(i, "final String? emoji;", "String? emoji;\n  int color;\n  String? font;\n\n  bool get isText =>\n      RegExp(r'[\\p{L}\\p{N}]', unicode: true).hasMatch(emoji ?? '');")
rep(i, "this.rotation = 0,", "this.rotation = 0,\n    this.color = 0xFFFFFFFF,\n    this.font,")

for p, n in (('sticker_view.dart', 'item'), ('overlay_painter.dart', 's')):
    rep(p, "style: kStickerTextStyle",
        "style: kStickerTextStyle.copyWith(\n color: Color(%s.color),\n fontFamily: %s.font,\n )" % (n, n))

l = 'sticker_layer.dart'
rep(l, "import 'sticker_view.dart';", "import 'sticker_view.dart';\nimport 'text_sheet.dart';")
rep(l, "onTap: () => store.select(s),", """onTap: () => store.select(s),
        onDoubleTap: s.isText
            ? () => showTextSheet(context, store, s)
            : null,""")
# the sticker builder needs a context for the sheet
rep(l, "_sticker(s, c.maxWidth, c.maxHeight)", "_sticker(context, s, c.maxWidth, c.maxHeight)")
rep(l, "Widget _sticker(StickerItem s,", "Widget _sticker(BuildContext context, StickerItem s,")

f = 'player_page.dart'
rep(f, "import 'sticker_item.dart';", "import 'sticker_item.dart';\nimport 'text_sheet.dart';")
cut(f, "  Future<void> _addText()", "  Future<void> _openTiming()", """  Future<void> _addText() async {
    await _vc.pause();
    if (!mounted) return;
    final start = _pos.value;
    var end = start + const Duration(seconds: 3);
    if (end > _vc.value.duration) end = _vc.value.duration;
    final item = StickerItem(
      emoji: 'متن',
      start: start,
      end: end,
      size: 0.7,
      cy: 0.25,
    );
    widget.pipeline.stickers.add(item);
    await showTextSheet(context, widget.pipeline.stickers, item);
  }

""")

h = 'photo_page.dart'
rep(h, "double y = 0.8;", "double y = 0.8;\n  double scale = 1;\n  double angle = 0;\n  double baseScale = 1;\n  double baseAngle = 0;")
cut(h, "  Widget _caption(", "  Widget _preview()", """  Widget _caption(_Caption item, double w, double h) {
    return Positioned(
      left: item.x * w,
      top: item.y * h,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: Transform.rotate(
          angle: item.angle,
          child: GestureDetector(
            onTap: () => setState(() => _sel = item),
            onScaleStart: (_) {
              item.baseScale = item.scale;
              item.baseAngle = item.angle;
              setState(() => _sel = item);
            },
            onScaleUpdate: (d) => setState(() {
              // The delta is in the rotated frame; turn it back.
              final move = Offset.fromDirection(
                d.focalPointDelta.direction + item.angle,
                d.focalPointDelta.distance,
              );
              item.x = (item.x + move.dx / w).clamp(0.0, 1.0);
              item.y = (item.y + move.dy / h).clamp(0.0, 1.0);
              item.scale = (item.baseScale * d.scale).clamp(0.3, 4.0);
              item.angle = item.baseAngle + d.rotation;
            }),
            child: Container(
              constraints: BoxConstraints(maxWidth: w * 0.9),
              foregroundDecoration: _sel == item
                  ? BoxDecoration(border: Border.all(color: Colors.white))
                  : null,
              child: ListenableBuilder(
                listenable: item.style,
                builder: (context, _) => SubtitleText(
                  text: item.text,
                  style: item.style,
                  fontSize:
                      item.style.sizeFactor * math.min(w, h) * item.scale,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

""")

for p, t in out.items():
    pathlib.Path('lib/' + p).write_text(t)
d = list(pathlib.Path('.').rglob('VIDEOSUB_DOCS.md'))
if d:
    d[0].write_text(d[0].read_text() + "\n## ۲۷. گام ۲۷ (VS27)\n\n- کشیدن زیرنویس در همه‌ی جهت‌ها، چرخش و اندازه‌ی کپشن عکس با دو انگشت، رنگ و فونت و ویرایش متن آزاد (text_sheet.dart، دو ضربه روی متن).\n- باز: استیکر و ذخیره‌ی پروژه‌ی عکس، کتابخانه‌ی استیکر، ذخیره‌ی اندازه در پروژه، ذخیره‌ی امن کلید، libx264.\n")
print('OK')
