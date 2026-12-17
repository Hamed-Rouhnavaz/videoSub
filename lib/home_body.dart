import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'engine_panel.dart';
import 'error_log.dart';
import 'glossary_page.dart';
import 'photo_page.dart';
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

  void _push(BuildContext context, Widget page) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Widget _card(List<Widget> children) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final canPlay = !p.busy && p.segments.isNotEmpty && p.videoPath != null;
    const gap = SizedBox(height: 10);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(colors: [c.primary, c.tertiary]),
          ),
          child: Text(
            'زیرنویس ویدیو\nو کپشن عکس',
            style: TextStyle(
              color: c.onPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              fontVariations: const [FontVariation('wght', 700)],
            ),
          ),
        ),
        _card([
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
          EnginePanel(p: p, url: url),
          gap,
          if (p.phase == Phase.transcribing)
            OutlinedButton.icon(
              onPressed: p.cancelRequested ? null : p.cancel,
              icon: const Icon(Icons.stop),
              label: const Text('توقف'),
            )
          else
            FilledButton.tonalIcon(
              onPressed:
                  (p.busy || p.videoPath == null) ? null : p.makeSubtitles,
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
        ]),
        _card([
          FilledButton.icon(
            onPressed: p.busy ? null : () => _push(context, const PhotoPage()),
            icon: const Icon(Icons.add_photo_alternate),
            label: const Text('کپشن روی عکس'),
          ),
          gap,
          OutlinedButton.icon(
            onPressed: p.busy ? null : onOpenProjects,
            icon: const Icon(Icons.folder_open),
            label: const Text('پروژه‌های ذخیره‌شده'),
          ),
          gap,
          OutlinedButton.icon(
            onPressed:
                p.busy ? null : () => _push(context, const GlossaryPage()),
            icon: const Icon(Icons.menu_book),
            label: const Text('واژه‌نامه'),
          ),
        ]),
        _card([
          const Text('تم برنامه'),
          gap,
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < kThemes.length; i++)
                ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: kThemes[i].seed),
                  label: Text(kThemes[i].name),
                  selected: themeIndex.value == i,
                  onSelected: (_) => setTheme(i),
                ),
            ],
          ),
        ]),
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
      ],
    );
  }
}
