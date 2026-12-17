import 'dart:async';

import 'package:flutter/widgets.dart';

import 'pipeline.dart';
import 'project_io.dart';

/// Saves the open project when something changed, and when the app goes to
/// the background.
class Autosaver with WidgetsBindingObserver {
  Autosaver(this.p);

  final Pipeline p;
  Timer? _timer;
  int _last = 0;
  bool _saving = false;

  int _fingerprint() {
    var h = Object.hash(p.trimStartMs, p.trimEndMs, p.segments.length);
    for (final s in p.segments) {
      h = Object.hash(
        h,
        s.start.inMilliseconds,
        s.end.inMilliseconds,
        s.text,
        s.style?.signature,
      );
    }
    for (final k in p.stickers.items) {
      h = Object.hash(
        h,
        k.emoji,
        k.imagePath,
        k.start.inMilliseconds,
        k.end.inMilliseconds,
        k.cx,
        k.cy,
        k.size,
        k.rotation,
        k.color,
        k.font,
      );
    }
    final st = p.style;
    h = Object.hash(
      h,
      st.fontFamily,
      st.sizeFactor,
      st.textColor.toARGB32(),
      st.bgColor.toARGB32(),
      st.bgOpacity,
      st.bold,
      st.outline,
      st.bottomFraction,
      st.centerX,
      st.wordMode.index,
      st.highlightColor.toARGB32(),
    );
    h = Object.hash(h, st.anim.index);
    return h;
  }

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _tick());
  }

  void stop() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _tick();
  }

  Future<void> _tick() async {
    if (_saving || p.busy || p.videoPath == null || p.segments.isEmpty) return;
    final f = _fingerprint();
    if (f == _last) return;
    _saving = true;
    try {
      await saveProject(p);
      _last = f;
    } catch (_) {
      // It is tried again on the next tick.
    } finally {
      _saving = false;
    }
  }
}
