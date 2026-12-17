import 'dart:typed_data';

/// Returns (offset, length) of the PCM data inside a WAV file.
(int, int) findWavData(Uint8List b) {
  var pos = 12;
  while (pos + 8 <= b.length) {
    final id = String.fromCharCodes(b.sublist(pos, pos + 4));
    final size = ByteData.sublistView(
      b,
      pos + 4,
      pos + 8,
    ).getUint32(0, Endian.little);
    if (id == 'data') {
      final start = pos + 8;
      final available = b.length - start;
      final len = (size == 0 || size > available) ? available : size;
      return (start, len - (len % 2));
    }
    pos += 8 + size + (size & 1);
  }
  throw const FormatException('بخش data در فایل WAV پیدا نشد');
}

/// Wraps 16 kHz mono PCM16 bytes into a WAV file.
Uint8List buildWavFile(Uint8List pcm) {
  final out = Uint8List(44 + pcm.length);
  final h = ByteData.sublistView(out, 0, 44);
  void tag(int offset, String text) {
    for (var i = 0; i < 4; i++) {
      h.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  h.setUint32(4, 36 + pcm.length, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  h.setUint32(16, 16, Endian.little);
  h.setUint16(20, 1, Endian.little);
  h.setUint16(22, 1, Endian.little);
  h.setUint32(24, 16000, Endian.little);
  h.setUint32(28, 32000, Endian.little);
  h.setUint16(32, 2, Endian.little);
  h.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  h.setUint32(40, pcm.length, Endian.little);
  out.setRange(44, out.length, pcm);
  return out;
}
