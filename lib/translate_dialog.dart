import 'package:flutter/material.dart';

import 'models.dart';
import 'progress_panel.dart';
import 'translator.dart';

/// Returns the number of translated subtitles, or null if cancelled.
Future<int?> showTranslateDialog(
  BuildContext context,
  List<SubtitleSegment> segs,
  String apiKey,
) {
  return showDialog<int>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _TranslateDialog(segs: segs, apiKey: apiKey),
  );
}

class _TranslateDialog extends StatefulWidget {
  const _TranslateDialog({required this.segs, required this.apiKey});

  final List<SubtitleSegment> segs;
  final String apiKey;

  @override
  State<_TranslateDialog> createState() => _TranslateDialogState();
}

class _TranslateDialogState extends State<_TranslateDialog> {
  bool _running = false;
  double _progress = 0;
  String? _error;

  Future<void> _run(TargetLanguage lang) async {
    setState(() {
      _running = true;
      _progress = 0;
      _error = null;
    });
    try {
      final n = await translateSegments(
        widget.segs,
        lang.english,
        widget.apiKey,
        (v) {
          if (mounted) setState(() => _progress = v);
        },
      );
      if (mounted) Navigator.of(context).pop(n);
    } on EngineException catch (e) {
      if (mounted) {
        setState(() {
          _running = false;
          _error = e.toString();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _running = false;
          _error = 'خطا: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_running,
      child: AlertDialog(
        title: const Text('ترجمه‌ی زیرنویس'),
        content: SingleChildScrollView(
          child: _running
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('در حال ترجمه...'),
                    const SizedBox(height: 12),
                    ProgressPanel(value: _progress),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(_error!),
                      ),
                    const Text('به چه زبانی ترجمه شود؟'),
                    for (final l in kLanguages)
                      ListTile(
                        dense: true,
                        title: Text(l.label),
                        onTap: () => _run(l),
                      ),
                  ],
                ),
        ),
        actions: [
          TextButton(
            onPressed: _running ? null : () => Navigator.of(context).pop(),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
  }
}
