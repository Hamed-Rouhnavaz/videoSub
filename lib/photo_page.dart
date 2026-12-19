import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageByteFormat;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

import 'ai_chat_page.dart';
import 'error_log.dart';
import 'story_tools.dart';
import 'frame_presets.dart';
import 'project_json.dart';
import 'style_prefs.dart';
import 'style_sheet.dart';
import 'subtitle_style.dart';
import 'subtitle_text.dart';

class _Item {
  _Item({this.text = '', this.image, required this.style});

  String text;
  final String? image;
  final SubtitleStyle style;
  double x = 0.5;
  double y = 0.8;
  double scale = 1;
  double angle = 0;
  double baseScale = 1;
  double baseAngle = 0;

  Map<String, dynamic> toJson() => {
    't': text,
    'i': image,
    's': styleToJson(style),
    'x': x,
    'y': y,
    'k': scale,
    'a': angle,
  };

  static _Item fromJson(Map<String, dynamic> m) {
    final style = SubtitleStyle();
    applyStyleJson(style, Map<String, dynamic>.from(m['s'] as Map));
    return _Item(text: m['t'] as String, image: m['i'] as String?, style: style)
      ..x = (m['x'] as num).toDouble()
      ..y = (m['y'] as num).toDouble()
      ..scale = (m['k'] as num).toDouble()
      ..angle = (m['a'] as num).toDouble();
  }
}

class _Slide {
  _Slide(this.path, this.size);

  final String path;
  final Size size;
  Alignment crop = Alignment.center;
  final List<_Item> items = [];
  double bright = 0;
  double contrast = 1;
  double sat = 1;
}

const _filters = [
  ('اصلی', 0.0, 1.0, 1.0),
  ('سیاه‌سفید', 0.0, 1.1, 0.0),
  ('روشن', 0.1, 1.05, 1.1),
  ('پرکنتراست', 0.0, 1.3, 1.1),
  ('کم‌رنگ', 0.05, 0.85, 0.6),
];

final _templates = <(String, String, double, void Function(SubtitleStyle))>[
  (
    'عنوان',
    'عنوان',
    0.3,
    (s) {
      s.sizeFactor = 0.09;
      s.bold = true;
      s.outline = true;
      s.bgOpacity = 0;
    },
  ),
  (
    'نقل‌قول',
    '«نقل‌قول»',
    0.5,
    (s) {
      s.sizeFactor = 0.06;
      s.bgOpacity = 0.55;
    },
  ),
  (
    'تخفیف',
    '۵۰٪ تخفیف',
    0.15,
    (s) {
      s.sizeFactor = 0.11;
      s.bold = true;
      s.bgColor = const Color(0xFFE53935);
      s.bgOpacity = 1;
      s.textColor = Colors.white;
    },
  ),
  (
    'زیرنویس',
    'متن',
    0.88,
    (s) {
      s.sizeFactor = 0.05;
      s.bgOpacity = 0.6;
    },
  ),
];

const _emojis = [
  '😍',
  '🥰',
  '😎',
  '🔥',
  '✨',
  '💖',
  '⭐',
  '🎉',
  '🎁',
  '🌸',
  '🌹',
  '🦋',
  '🐍',
  '🌙',
  '☀️',
  '🌈',
  '💎',
  '👑',
  '❤️',
  '💫',
  '🎀',
  '🛍️',
  '🏷️',
  '📍',
  '👗',
  '👠',
  '💄',
  '👜',
  '🕶️',
  '💍',
  '🎂',
  '☕',
];

ColorFilter _satFilter(double s) {
  const r = 0.2126, g = 0.7152, b = 0.0722;
  return ColorFilter.matrix([
    r * (1 - s) + s, g * (1 - s), b * (1 - s), 0, 0, //
    r * (1 - s), g * (1 - s) + s, b * (1 - s), 0, 0,
    r * (1 - s), g * (1 - s), b * (1 - s) + s, 0, 0,
    0, 0, 0, 1, 0,
  ]);
}

ColorFilter _contrastFilter(double c, double b) {
  final o = 255 * (b + 0.5 * (1 - c));
  return ColorFilter.matrix([
    c, 0, 0, 0, o, //
    0, c, 0, 0, o,
    0, 0, c, 0, o,
    0, 0, 0, 1, 0,
  ]);
}

class PhotoPage extends StatefulWidget {
  const PhotoPage({super.key});

  @override
  State<PhotoPage> createState() => _PhotoPageState();
}

class _PhotoPageState extends State<PhotoPage> {
  final GlobalKey _canvas = GlobalKey();
  final List<_Slide> _slides = [];
  int _cur = 0;
  _Item? _sel;
  double? _ratio;
  Timer? _timer;

  _Slide get _slide => _slides[_cur];

  @override
  void initState() {
    super.initState();
    _restore();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _queue() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 1), _save);
  }

  void _s(VoidCallback f) {
    setState(f);
    _queue();
  }

  Future<File> _draft() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/photo_draft.json');
  }

  Future<void> _save() async {
    try {
      final file = await _draft();
      await file.writeAsString(
        json.encode({
          'ratio': _ratio,
          'cur': _cur,
          'slides': [
            for (final s in _slides)
              {
                'p': s.path,
                'w': s.size.width,
                'h': s.size.height,
                'cx': s.crop.x,
                'cy': s.crop.y,
                'b': s.bright,
                'c': s.contrast,
                's': s.sat,
                'items': [for (final i in s.items) i.toJson()],
              },
          ],
        }),
      );
    } catch (e, st) {
      logError(e, st);
    }
  }

  Future<void> _restore() async {
    try {
      final file = await _draft();
      if (!file.existsSync()) return;
      final m = json.decode(await file.readAsString()) as Map<String, dynamic>;
      final slides = <_Slide>[];
      for (final raw in m['slides'] as List) {
        final d = raw as Map<String, dynamic>;
        if (!File(d['p'] as String).existsSync()) continue;
        final s =
            _Slide(
                d['p'] as String,
                Size((d['w'] as num).toDouble(), (d['h'] as num).toDouble()),
              )
              ..crop = Alignment(
                (d['cx'] as num).toDouble(),
                (d['cy'] as num).toDouble(),
              )
              ..bright = (d['b'] as num).toDouble()
              ..contrast = (d['c'] as num).toDouble()
              ..sat = (d['s'] as num).toDouble();
        for (final i in d['items'] as List) {
          final item = _Item.fromJson(i as Map<String, dynamic>);
          item.style.addListener(_queue);
          s.items.add(item);
        }
        slides.add(s);
      }
      if (!mounted || slides.isEmpty) return;
      setState(() {
        _slides.addAll(slides);
        _ratio = (m['ratio'] as num?)?.toDouble();
        _cur = ((m['cur'] as int?) ?? 0).clamp(0, slides.length - 1);
      });
    } catch (e, st) {
      logError(e, st);
    }
  }

  Future<void> _addFile(File f) async {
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

  void _assistant() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AiChatPage(
          attach: _slides.isEmpty ? null : _slide.path,
        ),
      ),
    );
  }

  Future<void> _ai() async {
    final f = await showAiSheet(context, _ratio ?? 9 / 16);
    if (f != null) await _addFile(f);
  }

  Future<void> _pick() async {
    const group = XTypeGroup(label: 'عکس', mimeTypes: ['image/*']);
    final files = await openFiles(acceptedTypeGroups: [group]);
    final added = <_Slide>[];
    for (final f in files) {
      final image = await decodeImageFromList(await f.readAsBytes());
      added.add(
        _Slide(f.path, Size(image.width.toDouble(), image.height.toDouble())),
      );
      image.dispose();
    }
    if (!mounted || added.isEmpty) return;
    _s(() {
      _slides.addAll(added);
      _cur = _slides.length - added.length;
      _sel = null;
    });
  }

  void _clear() {
    _s(() {
      _slides.clear();
      _cur = 0;
      _sel = null;
    });
  }

  Future<String?> _ask(String initial) {
    var value = initial;
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('متن کپشن'),
        content: TextFormField(
          initialValue: initial,
          autofocus: true,
          maxLines: 4,
          minLines: 1,
          onChanged: (v) => value = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(value.trim()),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );
  }

  Future<void> _addItem(
    String text, {
    String? image,
    double y = 0.8,
    void Function(SubtitleStyle)? tweak,
  }) async {
    final style = SubtitleStyle();
    await applyDefaultStyle(style);
    tweak?.call(style);
    style.addListener(_queue);
    if (!mounted) return;
    _s(() {
      final item = _Item(text: text, image: image, style: style)..y = y;
      _slide.items.add(item);
      _sel = item;
    });
  }

  Future<void> _addText() async {
    final text = await _ask('');
    if (text == null || text.isEmpty) return;
    await _addItem(text);
  }

  Future<void> _edit() async {
    final item = _sel!;
    final text = await _ask(item.text);
    if (text == null || text.isEmpty || !mounted) return;
    _s(() => item.text = text);
  }

  Future<void> _pickImageItem({bool logo = false}) async {
    const group = XTypeGroup(label: 'عکس', mimeTypes: ['image/*']);
    final f = await openFile(acceptedTypeGroups: [group]);
    if (f == null) return;
    if (logo) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('logo_path', f.path);
    }
    await _addItem('', image: f.path, y: logo ? 0.92 : 0.5);
  }

  Future<void> _logo() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('logo_path');
    if (!mounted) return;
    final v = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (saved != null && File(saved).existsSync())
              ListTile(
                title: const Text('افزودن لوگو به همه‌ی اسلایدها'),
                onTap: () => Navigator.of(context).pop('all'),
              ),
            ListTile(
              title: const Text('انتخاب لوگوی جدید'),
              onTap: () => Navigator.of(context).pop('new'),
            ),
          ],
        ),
      ),
    );
    if (v == 'new') {
      await _pickImageItem(logo: true);
    } else if (v == 'all' && saved != null) {
      final keep = _cur;
      for (var i = 0; i < _slides.length; i++) {
        _cur = i;
        await _addItem('', image: saved, y: 0.92, tweak: (s) {});
        _slide.items.last
          ..x = 0.85
          ..scale = 0.5;
      }
      _s(() => _cur = keep);
    }
  }

  Future<void> _templateSheet() async {
    final t = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i < _templates.length; i++)
              ActionChip(
                label: Text(_templates[i].$1),
                onPressed: () => Navigator.of(context).pop(i),
              ),
          ],
        ),
      ),
    );
    if (t == null) return;
    final tpl = _templates[t];
    await _addItem(tpl.$2, y: tpl.$3, tweak: tpl.$4);
  }

  Future<void> _stickerSheet() async {
    final e = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          alignment: WrapAlignment.center,
          children: [
            ListTile(
              title: const Text('استیکر از گالری'),
              onTap: () => Navigator.of(context).pop(''),
            ),
            for (final e in _emojis)
              InkWell(
                onTap: () => Navigator.of(context).pop(e),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(e, style: const TextStyle(fontSize: 28)),
                ),
              ),
          ],
        ),
      ),
    );
    if (e == null) return;
    if (e.isEmpty) {
      await _pickImageItem();
    } else {
      await _addItem(
        e,
        y: 0.5,
        tweak: (s) {
          s.sizeFactor = 0.15;
          s.bgOpacity = 0;
        },
      );
    }
  }

  Future<void> _filterSheet() {
    return showModalBottomSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) {
          final s = _slide;
          void apply(VoidCallback f) {
            _s(f);
            setSheet(() {});
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final f in _filters)
                        ActionChip(
                          label: Text(f.$1),
                          onPressed: () => apply(() {
                            s.bright = f.$2;
                            s.contrast = f.$3;
                            s.sat = f.$4;
                          }),
                        ),
                    ],
                  ),
                  const Text('روشنایی'),
                  Slider(
                    value: s.bright,
                    min: -0.3,
                    max: 0.3,
                    onChanged: (v) => apply(() => s.bright = v),
                  ),
                  const Text('کنتراست'),
                  Slider(
                    value: s.contrast,
                    min: 0.6,
                    max: 1.5,
                    onChanged: (v) => apply(() => s.contrast = v),
                  ),
                  const Text('رنگ'),
                  Slider(
                    value: s.sat,
                    min: 0,
                    max: 2,
                    onChanged: (v) => apply(() => s.sat = v),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _export({required bool share}) async {
    final messenger = ScaffoldMessenger.of(context);
    final keep = _cur;
    try {
      final dir = await getTemporaryDirectory();
      final files = <XFile>[];
      for (var i = 0; i < _slides.length; i++) {
        if (!mounted) return;
        setState(() {
          _cur = i;
          _sel = null;
        });
        await precacheImage(FileImage(File(_slides[i].path)), context);
        for (final it in _slides[i].items) {
          if (it.image == null || !mounted) continue;
          await precacheImage(FileImage(File(it.image!)), context);
        }
        await WidgetsBinding.instance.endOfFrame;
        await Future<void>.delayed(const Duration(milliseconds: 80));
        final box =
            _canvas.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final size = _slides[i].size;
        final ratio = box.size.width / box.size.height;
        final crop = math.min(size.width, size.height * ratio);
        final image = await box.toImage(
          pixelRatio: math.min(crop, 2160) / box.size.width,
        );
        final data = await image.toByteData(format: ImageByteFormat.png);
        image.dispose();
        final bytes = data!.buffer.asUint8List();
        if (share) {
          final path = '${dir.path}/videosub_photo_${i + 1}.png';
          await File(path).writeAsBytes(bytes);
          files.add(XFile(path, mimeType: 'image/png'));
        } else {
          await Gal.putImageBytes(bytes);
        }
      }
      if (share) {
        await SharePlus.instance.share(ShareParams(files: files));
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text('${_slides.length} عکس در گالری ذخیره شد.')),
        );
      }
    } catch (e, st) {
      logError(e, st);
      messenger.showSnackBar(SnackBar(content: Text('خطا: $e')));
    } finally {
      if (mounted) setState(() => _cur = keep);
    }
  }

  Widget _itemView(_Item it, double w, double h) {
    final base = math.min(w, h);
    final child = it.image != null
        ? Image.file(File(it.image!), width: base * 0.3 * it.scale)
        : ListenableBuilder(
            listenable: it.style,
            builder: (context, _) => SubtitleText(
              text: it.text,
              style: it.style,
              fontSize: it.style.sizeFactor * base * it.scale,
            ),
          );
    return Positioned(
      left: it.x * w,
      top: it.y * h,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: Transform.rotate(
          angle: it.angle,
          child: GestureDetector(
            onScaleStart: (_) {
              it.baseScale = it.scale;
              it.baseAngle = it.angle;
              setState(() => _sel = it);
            },
            onScaleUpdate: (d) => _s(() {
              final move = Offset.fromDirection(
                d.focalPointDelta.direction + it.angle,
                d.focalPointDelta.distance,
              );
              it.x = (it.x + move.dx / w).clamp(0.0, 1.0);
              it.y = (it.y + move.dy / h).clamp(0.0, 1.0);
              it.scale = (it.baseScale * d.scale).clamp(0.3, 4.0);
              it.angle = it.baseAngle + d.rotation;
            }),
            child: Container(
              constraints: BoxConstraints(maxWidth: w * 0.9),
              foregroundDecoration: _sel == it
                  ? BoxDecoration(border: Border.all(color: Colors.white))
                  : null,
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  Widget _preview() {
    final s = _slide;
    return Center(
      child: AspectRatio(
        aspectRatio: _ratio ?? s.size.width / s.size.height,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final h = box.maxHeight;
            return RepaintBoundary(
              key: _canvas,
              child: ClipRect(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: () => setState(() => _sel = null),
                        onPanUpdate: (d) => _s(() {
                          s.crop = Alignment(
                            (s.crop.x - d.delta.dx * 2 / w).clamp(-1.0, 1.0),
                            (s.crop.y - d.delta.dy * 2 / h).clamp(-1.0, 1.0),
                          );
                        }),
                        child: ColorFiltered(
                          colorFilter: _contrastFilter(s.contrast, s.bright),
                          child: ColorFiltered(
                            colorFilter: _satFilter(s.sat),
                            child: Image.file(
                              File(s.path),
                              fit: BoxFit.cover,
                              alignment: s.crop,
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (final it in s.items) _itemView(it, w, h),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _btn(IconData icon, String label, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Opacity(
          opacity: onTap == null ? 0.4 : 1,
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

  @override
  Widget build(BuildContext context) {
    final has = _slides.isNotEmpty;
    final sel = _sel;
    final textSel = sel != null && sel.image == null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('کپشن عکس'),
        actions: [
          IconButton(
            onPressed: has ? _clear : null,
            icon: const Icon(Icons.restart_alt),
          ),
          IconButton(
            onPressed: has ? () => _export(share: false) : null,
            icon: const Icon(Icons.save_alt),
          ),
          IconButton(
            onPressed: has ? () => _export(share: true) : null,
            icon: const Icon(Icons.share),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: has
                  ? _preview()
                  : Center(
                      child: FilledButton.icon(
                        onPressed: _pick,
                        icon: const Icon(Icons.photo),
                        label: const Text('انتخاب عکس'),
                      ),
                    ),
            ),
            if (has) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final r in kFrames)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(r.$1),
                          selected: _ratio == r.$2,
                          onSelected: (_) => _s(() => _ratio = r.$2),
                        ),
                      ),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < _slides.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text('${i + 1}'),
                          selected: _cur == i,
                          onSelected: (_) => setState(() {
                            _cur = i;
                            _sel = null;
                          }),
                        ),
                      ),
                    IconButton(onPressed: _pick, icon: const Icon(Icons.add)),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _btn(Icons.wallpaper, 'پس‌زمینه', _background),
                    _btn(Icons.auto_awesome, 'هوش مصنوعی', _ai),
                    _btn(Icons.forum, 'دستیار', _assistant),
                    _btn(Icons.title, 'متن', _addText),
                    _btn(Icons.dashboard_customize, 'قالب', _templateSheet),
                    _btn(Icons.emoji_emotions, 'استیکر', _stickerSheet),
                    _btn(Icons.branding_watermark, 'لوگو', _logo),
                    _btn(Icons.tune, 'فیلتر', _filterSheet),
                    _btn(Icons.edit, 'ویرایش', textSel ? _edit : null),
                    _btn(
                      Icons.palette,
                      'استایل',
                      textSel ? () => showStyleSheet(context, sel.style) : null,
                    ),
                    _btn(
                      Icons.delete,
                      'حذف',
                      sel == null
                          ? null
                          : () => _s(() {
                              _slide.items.remove(sel);
                              _sel = null;
                            }),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
