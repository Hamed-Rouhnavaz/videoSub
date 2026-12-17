import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'edit_dialog.dart';
import 'export_dialog.dart';
import 'export_job.dart';
import 'export_picker.dart';
import 'find_dialog.dart';
import 'project_io.dart';
import 'seek_bar.dart';
import 'frame_presets.dart';
import 'srt_share.dart';
import 'timing_ops.dart';
import 'translate_dialog.dart';
import 'translator.dart';
import 'trim_sheet.dart';
import 'undo_history.dart';
import 'models.dart';
import 'pipeline.dart';
import 'segment_list.dart';
import 'segment_ops.dart';
import 'player_tabs.dart';
import 'sticker_tab.dart';
import 'sticker_item.dart';
import 'style_sheet.dart';
import 'video_with_subtitles.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key, required this.pipeline});

  final Pipeline pipeline;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late final VideoPlayerController _vc;
  Timer? _timer;
  final ValueNotifier<Duration> _pos = ValueNotifier(Duration.zero);
  bool _ready = false;
  bool _playing = false;
  int _current = -1;
  String? _error;

  List<SubtitleSegment> get _segs => widget.pipeline.segments;

  @override
  void initState() {
    super.initState();
    _vc = VideoPlayerController.file(File(widget.pipeline.videoPath!));
    _vc
        .initialize()
        .then((_) {
          if (!mounted) return;
          setState(() => _ready = true);
          _timer = Timer.periodic(
            const Duration(milliseconds: 120),
            (_) => _poll(),
          );
        })
        .catchError((Object e) {
          if (mounted) setState(() => _error = 'خطا در پخش ویدیو: $e');
        });
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (widget.pipeline.projectId != null) {
      saveProject(widget.pipeline).catchError((Object _) {});
    }
    _pos.dispose();
    _vc.dispose();
    super.dispose();
  }

  Future<void> _poll() async {
    final pos = await _vc.position;
    if (pos == null || !mounted) return;
    _pos.value = pos;
    final trimEnd = widget.pipeline.trimEndMs;
    if (trimEnd != null &&
        pos.inMilliseconds >= trimEnd &&
        _vc.value.isPlaying) {
      await _vc.pause();
      await _vc.seekTo(Duration(milliseconds: widget.pipeline.trimStartMs));
      return;
    }
    final idx = _segs.indexWhere((s) => pos >= s.start && pos < s.end);
    final playing = _vc.value.isPlaying;
    if (idx != _current || playing != _playing) {
      setState(() {
        _current = idx;
        _playing = playing;
      });
    }
  }

  Future<void> _editSegmentStyle(SubtitleSegment s) async {
    final custom = (s.style ?? widget.pipeline.style).copy();
    s.style = custom;
    await _vc.pause();
    await _vc.seekTo(s.start + const Duration(milliseconds: 150));
    if (!mounted) return;
    await showStyleSheet(
      context,
      custom,
      onReset: () {
        s.style = null;
        setState(() {});
      },
    );
    if (mounted) setState(() {});
  }

  void _undo() {
    final prev = widget.pipeline.history.pop();
    if (prev == null) return;
    _segs
      ..clear()
      ..addAll(prev);
    setState(() {});
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تغییر برگردانده شد.')));
  }

  Future<void> _replaceWord(String word) async {
    if (word.isEmpty) return;
    await _vc.pause();
    if (!mounted) return;
    final before = copySegments(_segs);
    final n = await showFindDialog(context, _segs, initial: word);
    if (n != null) widget.pipeline.history.save(before);
    if (!mounted) return;
    setState(() {});
    if (n != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$n مورد جایگزین شد.')));
    }
  }

  Future<void> _addSegment() async {
    await _vc.pause();
    if (!mounted) return;
    final before = copySegments(_segs);
    final start = _pos.value;
    final s = SubtitleSegment(start, start + const Duration(seconds: 2), '');
    _segs
      ..add(s)
      ..sort((a, b) => a.start.compareTo(b.start));
    final r = await showEditDialog(context, s);
    if (r == null || s.text.trim().isEmpty) {
      _segs.remove(s);
    } else {
      widget.pipeline.history.save(before);
      applyEditResult(_segs, s, r);
    }
    _segs.sort((a, b) => a.start.compareTo(b.start));
    if (mounted) setState(() {});
  }

  Future<void> _translate() async {
    await _vc.pause();
    if (!mounted) return;
    final key = widget.pipeline.groq.apiKey;
    final before = copySegments(_segs);
    final n = await showTranslateDialog(context, _segs, key);
    if (n != null) widget.pipeline.history.save(before);
    if (!mounted) return;
    setState(() {});
    if (n != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$n زیرنویس ترجمه شد.')));
    }
  }

  void _restore() {
    widget.pipeline.history.save(copySegments(_segs));
    restoreOriginals(_segs);
    setState(() {});
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('متن اصلی برگردانده شد.')));
  }

  Future<void> _togglePlay() async {
    if (_playing) {
      await _vc.pause();
      return;
    }
    final p = widget.pipeline;
    final ms = _pos.value.inMilliseconds;
    final end = p.trimEndMs ?? _vc.value.duration.inMilliseconds;
    if (ms < p.trimStartMs || ms >= end) {
      await _vc.seekTo(Duration(milliseconds: p.trimStartMs));
    }
    await _vc.play();
  }

  Future<void> _openTrim() async {
    await _vc.pause();
    if (!mounted) return;
    await showTrimSheet(
      context,
      pipeline: widget.pipeline,
      total: _vc.value.duration,
      current: () => _pos.value,
      onSeek: _vc.seekTo,
    );
  }

  Future<void> _openFind() async {
    await _vc.pause();
    if (!mounted) return;
    final before = copySegments(_segs);
    final n = await showFindDialog(context, _segs);
    if (n != null) widget.pipeline.history.save(before);
    if (!mounted) return;
    setState(() {});
    if (n != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$n مورد جایگزین شد.')));
    }
  }

  Future<void> _shift() async {
    await _vc.pause();
    if (!mounted) return;
    final ms = await showShiftDialog(context);
    if (ms == null || !mounted) return;
    widget.pipeline.history.save(copySegments(_segs));
    shiftSegments(_segs, ms);
    setState(() {});
  }

  void _fixTimings() {
    final before = copySegments(_segs);
    final n = fixTimings(_segs);
    if (n > 0) widget.pipeline.history.save(before);
    setState(() {});
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$n زیرنویس مرتب شد.')));
  }

  Future<void> _addText() async {
    await _vc.pause();
    if (!mounted) return;
    var value = '';
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('متن روی ویدیو'),
        content: TextFormField(autofocus: true, onChanged: (v) => value = v),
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
      StickerItem(emoji: text, start: start, end: end, size: 0.7, cy: 0.25),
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

  void _onMenu(String v) {
    switch (v) {
      case 'shift':
        _shift();
      case 'fix':
        _fixTimings();
      case 'add':
        _addSegment();
      case 'translate':
        _translate();
      case 'restore':
        _restore();
      case 'trim':
        _openTrim();
      case 'find':
        _openFind();
      case 'save':
        _saveProject();
      case 'srt':
        _shareSrt();
    }
  }

  Future<void> _saveProject() async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(content: Text('در حال ذخیره‌ی پروژه...')),
    );
    try {
      await saveProject(widget.pipeline);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(const SnackBar(content: Text('پروژه ذخیره شد.')));
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text('خطا در ذخیره: $e')));
    }
  }

  Future<void> _shareSrt() async {
    try {
      await shareSrt(
        _segs,
        startMs: widget.pipeline.trimStartMs,
        endMs: widget.pipeline.trimEndMs,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('خطا در ارسال: $e')));
    }
  }

  Future<void> _export() async {
    await _vc.pause();
    if (!mounted) return;
    final quality = await pickExportQuality(context);
    if (quality == null || !mounted) return;
    final p = widget.pipeline;
    final job = ExportJob();
    job.run(
      videoPath: p.videoPath!,
      segments: _segs,
      stickers: p.stickers.items,
      style: p.style,
      size: _vc.value.size,
      startMs: p.trimStartMs,
      endMs: p.trimEndMs ?? _vc.value.duration.inMilliseconds,
      quality: quality,
      denoise: p.denoise,
    );
    await showExportDialog(context, job);
    job.dispose();
  }

  Future<void> _openStyle() async {
    await _vc.pause();
    if (_current < 0 && _segs.isNotEmpty) {
      await _vc.seekTo(_segs.first.start + const Duration(milliseconds: 200));
    }
    if (!mounted) return;
    await showStyleSheet(context, widget.pipeline.style);
  }

  Future<void> _edit(SubtitleSegment s) async {
    await _vc.pause();
    if (!mounted) return;
    final before = copySegments(_segs);
    final r = await showEditDialog(context, s);
    if (r != null) {
      widget.pipeline.history.save(before);
      applyEditResult(_segs, s, r);
      if (r.action == EditAction.style) await _editSegmentStyle(s);
    }
    _segs.sort((a, b) => a.start.compareTo(b.start));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cur = (_current >= 0 && _current < _segs.length)
        ? _segs[_current]
        : null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('زیرنویس روی ویدیو'),
        actions: [
          IconButton(
            onPressed: widget.pipeline.history.canUndo ? _undo : null,
            icon: const Icon(Icons.undo),
          ),
          PopupMenuButton<String>(
            onSelected: _onMenu,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'add', child: Text('افزودن زیرنویس')),
              PopupMenuItem(value: 'translate', child: Text('ترجمه‌ی زیرنویس')),
              PopupMenuItem(
                value: 'restore',
                child: Text('بازگرداندن متن اصلی'),
              ),
              PopupMenuItem(value: 'find', child: Text('پیدا و جایگزین')),
              PopupMenuItem(value: 'save', child: Text('ذخیره‌ی پروژه')),
              PopupMenuItem(value: 'srt', child: Text('ارسال زیرنویس (SRT)')),
            ],
          ),
        ],
      ),
      bottomNavigationBar: !_ready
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
          ? Center(child: Text(_error!))
          : !_ready
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                VideoWithSubtitles(
                  controller: _vc,
                  style: widget.pipeline.style,
                  stickers: widget.pipeline.stickers,
                  position: _pos,
                  segment: cur,
                  onTapSubtitle: () {
                    if (cur != null) _edit(cur);
                  },
                ),
                SeekBar(
                  position: _pos,
                  total: _vc.value.duration,
                  onSeek: _vc.seekTo,
                ),
                IconButton(
                  iconSize: 40,
                  onPressed: _togglePlay,
                  icon: Icon(_playing ? Icons.pause_circle : Icons.play_circle),
                ),
                const Divider(height: 1),
                Expanded(
                  child: PlayerTabs(
                    list: SegmentList(
                      segments: _segs,
                      current: _current,
                      onSeek: (s) => _vc.seekTo(s.start),
                      onEdit: _edit,
                      onWord: _replaceWord,
                    ),
                    stickers: StickerTab(
                      store: widget.pipeline.stickers,
                      position: () => _pos.value,
                      total: _vc.value.duration,
                      onSeek: _vc.seekTo,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
