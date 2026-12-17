import 'package:flutter/material.dart';

import 'engine_panel.dart';
import 'error_log.dart';
import 'glossary_page.dart';
import 'pipeline.dart';
import 'pipeline_run.dart';
import 'pipeline_setup.dart';
import 'pipeline_text.dart';
import 'progress_panel.dart';

class HomeBody extends StatelessWidget {
  const HomeBody({
    super.key,
    required this.p,
    required this.url,
    required this.onOpenPlayer,
    required this.onOpenProjects,
  });

  final Pipeline p;
  final TextEditingController url;
  final VoidCallback onOpenPlayer;
  final VoidCallback onOpenProjects;

  @override
  Widget build(BuildContext context) {
    final transcribing = p.phase == Phase.transcribing;
    final canPlay = !p.busy && p.segments.isNotEmpty && p.videoPath != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: p.busy ? null : p.pickVideo,
            icon: const Icon(Icons.video_file),
            label: const Text('۱. انتخاب ویدیو'),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('حذف نویز صدا'),
            subtitle: const Text('روی تشخیص گفتار و صدای ویدیوی خروجی اثر می‌گذارد'),
            value: p.denoise,
            onChanged: p.busy
                ? null
                : (v) {
                    p.denoise = v;
                    p.refresh();
                  },
          ),
          EnginePanel(p: p, url: url),
          const SizedBox(height: 12),
          if (transcribing)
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
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: canPlay ? onOpenPlayer : null,
            icon: const Icon(Icons.play_circle),
            label: const Text('۳. مشاهده و ویرایش روی ویدیو'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: p.busy
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const GlossaryPage(),
                      ),
                    ),
            icon: const Icon(Icons.menu_book),
            label: const Text('واژه‌نامه'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: p.busy ? null : onOpenProjects,
            icon: const Icon(Icons.folder_open),
            label: const Text('پروژه‌های ذخیره‌شده'),
          ),
          TextButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              if (!await shareErrorLog()) {
                messenger.showSnackBar(
                  const SnackBar(content: Text('هنوز خطایی ثبت نشده.')),
                );
              }
            },
            icon: const Icon(Icons.bug_report),
            label: const Text('ارسال گزارش خطا'),
          ),
          const SizedBox(height: 16),
          if (p.busy) ProgressPanel(value: p.barValue),
          const SizedBox(height: 12),
          Text(p.shownStatus),
        ],
      ),
    );
  }
}
