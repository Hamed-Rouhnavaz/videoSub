import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'overlay_painter.dart';
import 'overlay_timeline.dart';
import 'subtitle_style.dart';

class OverlayPlan {
  const OverlayPlan(this.listPath, this.frames);

  final String listPath;
  final int frames;
}

/// Renders every distinct overlay state to a transparent PNG and writes an
/// FFmpeg concat list that plays them for the right durations.
Future<OverlayPlan> renderOverlays({
  required List<OverlaySlice> states,
  required SubtitleStyle style,
  required Size size,
  required String dir,
  required void Function(double) onProgress,
}) async {
  final folder = Directory(dir);
  if (folder.existsSync()) folder.deleteSync(recursive: true);
  folder.createSync(recursive: true);

  final images = await _loadImages(states);
  final files = <String, String>{};
  final list = StringBuffer();
  var count = 0;
  String? lastPath;
  for (var i = 0; i < states.length; i++) {
    final s = states[i];
    final key = s.isBlank ? 'blank' : s.key;
    var path = files[key];
    if (path == null) {
      path = '$dir/f${count.toString().padLeft(5, '0')}.png';
      count++;
      await _renderPng(path, style, size, s, images);
      files[key] = path;
    }
    list.writeln("file '$path'");
    list.writeln('duration ${(s.durationMs / 1000).toStringAsFixed(3)}');
    lastPath = path;
    onProgress((i + 1) / states.length);
  }
  if (lastPath != null) list.writeln("file '$lastPath'");
  final listPath = '$dir/list.txt';
  await File(listPath).writeAsString(list.toString());
  return OverlayPlan(listPath, count);
}

Future<void> _renderPng(
  String path,
  SubtitleStyle style,
  Size size,
  OverlaySlice s,
  Map<String, ui.Image> images,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paintOverlay(canvas, size, s.style, s.text, s.stickers, images, s.anim);
  final picture = recorder.endRecording();
  final img = await picture.toImage(size.width.round(), size.height.round());
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  picture.dispose();
  await File(path).writeAsBytes(data!.buffer.asUint8List());
}

Future<Map<String, ui.Image>> _loadImages(List<OverlaySlice> states) async {
  final out = <String, ui.Image>{};
  for (final st in states) {
    for (final k in st.stickers) {
      final p = k.imagePath;
      if (p == null || out.containsKey(p)) continue;
      final codec = await ui.instantiateImageCodec(await File(p).readAsBytes());
      out[p] = (await codec.getNextFrame()).image;
    }
  }
  return out;
}
