import 'package:flutter/material.dart';

import 'pipeline.dart';
import 'pipeline_run.dart';
import 'pipeline_setup.dart';
import 'pipeline_text.dart';

class HomeBody extends StatelessWidget {
  const HomeBody({
    super.key,
    required this.p,
    required this.url,
    required this.onOpenPlayer,
  });

  final Pipeline p;
  final TextEditingController url;
  final VoidCallback onOpenPlayer;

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
          const SizedBox(height: 8),
          TextField(
            controller: url,
            enabled: !p.busy,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'آدرس فایل مدل',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: p.busy ? null : () => p.downloadModel(url.text.trim()),
            icon: const Icon(Icons.download),
            label: const Text('۲. دانلود مدل (فقط یک بار)'),
          ),
          const SizedBox(height: 8),
          if (transcribing)
            OutlinedButton.icon(
              onPressed: p.cancelRequested ? null : p.cancel,
              icon: const Icon(Icons.stop),
              label: const Text('توقف'),
            )
          else
            FilledButton.tonalIcon(
              onPressed: (p.busy || p.wavPath == null) ? null : p.makeSubtitles,
              icon: const Icon(Icons.subtitles),
              label: const Text('۳. ساخت زیرنویس'),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: canPlay ? onOpenPlayer : null,
            icon: const Icon(Icons.play_circle),
            label: const Text('۴. مشاهده و ویرایش روی ویدیو'),
          ),
          const SizedBox(height: 16),
          if (p.busy) LinearProgressIndicator(value: p.barValue),
          const SizedBox(height: 16),
          Text(p.shownStatus),
        ],
      ),
    );
  }
}
