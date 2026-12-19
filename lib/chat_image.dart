import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

/// Shrinks a photo to 768 px wide and returns it as a PNG data URL, small
/// enough for the vision request.
Future<String> chatImageDataUrl(String path) async {
  final bytes = await File(path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: 768);
  final frame = await codec.getNextFrame();
  codec.dispose();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
  frame.image.dispose();
  final b64 = base64Encode(data!.buffer.asUint8List());
  return 'data:image/png;base64,$b64';
}
