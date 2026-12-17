import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageByteFormat;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'error_log.dart';
import 'frame_presets.dart';
import 'style_prefs.dart';
import 'style_sheet.dart';
import 'subtitle_style.dart';
import 'subtitle_text.dart';

class _Caption {
  _Caption(this.text, this.style);

  String text;
  final SubtitleStyle style;
  double x = 0.5;
  double y = 0.8;
  double scale = 1;
  double angle = 0;
  double baseScale = 1;
  double baseAngle = 0;
}

class PhotoPage extends StatefulWidget {
  const PhotoPage({super.key});

  @override
  State<PhotoPage> createState() => _PhotoPageState();
}

class _PhotoPageState extends State<PhotoPage> {
  final GlobalKey _canvas = GlobalKey();
  final List<_Caption> _items = [];
  _Caption? _sel;
  File? _file;
  Size _image = const Size(1, 1);
  double? _ratio;
  Alignment _crop = Alignment.center;

  Future<void> _pick() async {
    const group = XTypeGroup(label: 'عکس', mimeTypes: ['image/*']);
    final picked = await openFile(acceptedTypeGroups: [group]);
    if (picked == null) return;
    final image = await decodeImageFromList(await picked.readAsBytes());
    final size = Size(image.width.toDouble(), image.height.toDouble());
    image.dispose();
    if (!mounted) return;
    setState(() {
      _file = File(picked.path);
      _image = size;
      _crop = Alignment.center;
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

  Future<void> _add() async {
    final text = await _ask('');
    if (text == null || text.isEmpty) return;
    final style = SubtitleStyle();
    await applyDefaultStyle(style);
    if (!mounted) return;
    setState(() {
      _sel = _Caption(text, style);
      _items.add(_sel!);
    });
  }

  Future<void> _edit() async {
    final s = _sel!;
    final text = await _ask(s.text);
    if (text == null || text.isEmpty || !mounted) return;
    setState(() => s.text = text);
  }

  Future<void> _export({required bool share}) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      setState(() => _sel = null);
      await WidgetsBinding.instance.endOfFrame;
      final box =
          _canvas.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ratio = box.size.width / box.size.height;
      final crop = math.min(_image.width, _image.height * ratio);
      final image = await box.toImage(
        pixelRatio: math.min(crop, 2160) / box.size.width,
      );
      final data = await image.toByteData(format: ImageByteFormat.png);
      image.dispose();
      final bytes = data!.buffer.asUint8List();
      if (share) {
        final dir = await getTemporaryDirectory();
        final path = '${dir.path}/videosub_photo.png';
        await File(path).writeAsBytes(bytes);
        await SharePlus.instance.share(
          ShareParams(files: [XFile(path, mimeType: 'image/png')]),
        );
      } else {
        await Gal.putImageBytes(bytes);
        messenger.showSnackBar(
          const SnackBar(content: Text('عکس در گالری ذخیره شد.')),
        );
      }
    } catch (e, st) {
      logError(e, st);
      messenger.showSnackBar(SnackBar(content: Text('خطا: $e')));
    }
  }

  Widget _caption(_Caption item, double w, double h) {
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
                  fontSize: item.style.sizeFactor * math.min(w, h) * item.scale,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _preview() {
    return Center(
      child: AspectRatio(
        aspectRatio: _ratio ?? _image.width / _image.height,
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
                        onPanUpdate: (d) => setState(() {
                          _crop = Alignment(
                            (_crop.x - d.delta.dx * 2 / w).clamp(-1.0, 1.0),
                            (_crop.y - d.delta.dy * 2 / h).clamp(-1.0, 1.0),
                          );
                        }),
                        child: Image.file(
                          _file!,
                          fit: BoxFit.cover,
                          alignment: _crop,
                        ),
                      ),
                    ),
                    for (final item in _items) _caption(item, w, h),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final has = _file != null;
    final sel = _sel;
    return Scaffold(
      appBar: AppBar(
        title: const Text('کپشن عکس'),
        actions: [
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
                          onSelected: (_) => setState(() => _ratio = r.$2),
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(onPressed: _pick, icon: const Icon(Icons.photo)),
                  IconButton.filled(
                    onPressed: _add,
                    icon: const Icon(Icons.add),
                  ),
                  IconButton(
                    onPressed: sel == null ? null : _edit,
                    icon: const Icon(Icons.edit),
                  ),
                  IconButton(
                    onPressed: sel == null
                        ? null
                        : () => showStyleSheet(context, sel.style),
                    icon: const Icon(Icons.palette),
                  ),
                  IconButton(
                    onPressed: sel == null
                        ? null
                        : () => setState(() {
                            _items.remove(sel);
                            _sel = null;
                          }),
                    icon: const Icon(Icons.delete),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
