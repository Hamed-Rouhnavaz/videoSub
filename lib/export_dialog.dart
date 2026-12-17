import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'export_job.dart';
import 'progress_panel.dart';

Future<void> showExportDialog(BuildContext context, ExportJob job) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => ListenableBuilder(
      listenable: job,
      builder: (context, _) => PopScope(
        canPop: !job.running,
        child: AlertDialog(
          title: const Text('خروجی ویدیو'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProgressPanel(value: job.progress),
                const SizedBox(height: 12),
                Text(job.status),
                if (job.info.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(job.info, style: const TextStyle(fontSize: 12)),
                ],
              ],
            ),
          ),
          actions: [
            if (!job.running && job.outPath != null)
              TextButton.icon(
                onPressed: () => SharePlus.instance.share(
                  ShareParams(
                    files: [XFile(job.outPath!, mimeType: 'video/mp4')],
                  ),
                ),
                icon: const Icon(Icons.share),
                label: const Text('ارسال'),
              ),
            if (job.running)
              TextButton(
                onPressed: job.cancelled ? null : job.cancel,
                child: const Text('لغو'),
              ),
            TextButton(
              onPressed: job.running
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: const Text('بستن'),
            ),
          ],
        ),
      ),
    ),
  );
}
