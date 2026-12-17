import 'package:flutter/material.dart';

import 'pipeline.dart';
import 'pipeline_run.dart';
import 'pipeline_setup.dart';
import 'pipeline_text.dart';
import 'progress_panel.dart';

class HomeBody extends StatelessWidget {
  const HomeBody({
    super.key,
    required this.p,
    required this.onOpenPlayer,
    required this.onOpenProjects,
  });

  final Pipeline p;
  final VoidCallback onOpenPlayer;
  final VoidCallback onOpenProjects;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final canPlay = !p.busy && p.segments.isNotEmpty && p.videoPath != null;
    const gap = SizedBox(height: 12);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(colors: [c.primary, c.tertiary]),
          ),
          child: Text(
            'زیرنویس فارسی\nروی ویدیوی تو',
            style: TextStyle(color: c.onPrimary, fontSize: 24),
          ),
        ),
        gap,
        FilledButton.icon(
          onPressed: p.busy ? null : p.pickVideo,
          icon: const Icon(Icons.video_file),
          label: const Text('۱. انتخاب ویدیو'),
        ),
        SwitchListTile(
          title: const Text('حذف نویز صدا'),
          value: p.denoise,
          onChanged: p.busy
              ? null
              : (v) {
                  p.denoise = v;
                  p.refresh();
                },
        ),
        if (p.phase == Phase.transcribing)
          OutlinedButton.icon(
            onPressed: p.cancelRequested ? null : p.cancel,
            icon: const Icon(Icons.stop),
            label: const Text('توقف'),
          )
        else
          FilledButton.tonalIcon(
            onPressed: (p.busy || p.videoPath == null) ? null : p.makeSubtitles,
            icon: const Icon(Icons.subtitles),
            label: const Text('۲. ساخت زیرنویس'),
          ),
        gap,
        FilledButton.icon(
          onPressed: canPlay ? onOpenPlayer : null,
          icon: const Icon(Icons.play_circle),
          label: const Text('۳. مشاهده و ویرایش'),
        ),
        gap,
        if (p.busy) ProgressPanel(value: p.barValue),
        Text(p.shownStatus, textAlign: TextAlign.center),
        gap,
        OutlinedButton.icon(
          onPressed: p.busy ? null : onOpenProjects,
          icon: const Icon(Icons.folder_open),
          label: const Text('پروژه‌های ذخیره‌شده'),
        ),
      ],
    );
  }
}
