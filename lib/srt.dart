import 'models.dart';

String srtTime(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final ms = (d.inMilliseconds % 1000).toString().padLeft(3, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)},$ms';
}

String buildSrt(List<SubtitleSegment> segments) {
  final sorted = [...segments]..sort((a, b) => a.start.compareTo(b.start));
  final b = StringBuffer();
  for (var i = 0; i < sorted.length; i++) {
    final s = sorted[i];
    b.writeln(i + 1);
    b.writeln('${srtTime(s.start)} --> ${srtTime(s.end)}');
    b.writeln(s.text);
    b.writeln();
  }
  return b.toString();
}
