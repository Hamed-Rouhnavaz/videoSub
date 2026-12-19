import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:shared_preferences/shared_preferences.dart';

import 'image_engine.dart';

class CloudflareKeys {
  const CloudflareKeys(this.accountId, this.token);

  final String accountId;
  final String token;

  bool get ready => accountId.isNotEmpty && token.isNotEmpty;

  static Future<CloudflareKeys> load() async {
    final prefs = await SharedPreferences.getInstance();
    return CloudflareKeys(
      prefs.getString('cf_account_id') ?? '',
      prefs.getString('cf_api_token') ?? '',
    );
  }

  static Future<void> save(String accountId, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cf_account_id', accountId.trim());
    await prefs.setString('cf_api_token', token.trim());
  }
}

class ImageResult {
  const ImageResult(this.bytes, this.engine);

  final Uint8List bytes;
  final String engine;
}

/// Tries Cloudflare first (when its keys are saved), then Pollinations.
Future<ImageResult> makeImage(String prompt, int width, int height) async {
  final keys = await CloudflareKeys.load();
  final engines = <ImageEngine>[
    if (keys.ready) CloudflareEngine(keys.accountId, keys.token),
    PollinationsEngine(),
  ];
  final errors = <String>[];
  for (final e in engines) {
    try {
      return ImageResult(await e.generate(prompt, width, height), e.name);
    } catch (err) {
      final msg = err.toString().replaceFirst('Exception: ', '');
      errors.add('${e.name}: $msg');
    }
  }
  throw Exception(errors.join('\n'));
}

bool isPng(Uint8List b) => b.length > 4 && b[0] == 0x89 && b[1] == 0x50;

/// Centre-crops an image to the wanted width/height ratio.
Future<Uint8List> cropToRatio(Uint8List bytes, double ratio) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  codec.dispose();
  final img = frame.image;
  final w = img.width.toDouble();
  final h = img.height.toDouble();
  if ((w / h - ratio).abs() < 0.02) {
    img.dispose();
    return bytes;
  }
  var cw = w;
  var ch = h;
  if (w / h > ratio) {
    cw = h * ratio;
  } else {
    ch = w / ratio;
  }
  final rec = ui.PictureRecorder();
  ui.Canvas(rec).drawImageRect(
    img,
    ui.Rect.fromLTWH((w - cw) / 2, (h - ch) / 2, cw, ch),
    ui.Rect.fromLTWH(0, 0, cw, ch),
    ui.Paint()..filterQuality = ui.FilterQuality.high,
  );
  final out = await rec.endRecording().toImage(cw.round(), ch.round());
  final data = await out.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  out.dispose();
  return data!.buffer.asUint8List();
}
