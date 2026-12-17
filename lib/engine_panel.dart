import 'package:flutter/material.dart';

import 'api_key_store.dart';
import 'pipeline.dart';
import 'pipeline_setup.dart';

class EnginePanel extends StatefulWidget {
  const EnginePanel({super.key, required this.p, required this.url});

  final Pipeline p;
  final TextEditingController url;

  @override
  State<EnginePanel> createState() => _EnginePanelState();
}

class _EnginePanelState extends State<EnginePanel> {
  final TextEditingController _key = TextEditingController();
  String _note = '';

  @override
  void initState() {
    super.initState();
    ApiKeyStore.load().then((k) {
      widget.p.groq.apiKey = k;
      if (mounted) setState(() => _key.text = k);
    });
  }

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _saveKey() async {
    await ApiKeyStore.save(_key.text);
    widget.p.groq.apiKey = _key.text.trim();
    if (mounted) setState(() => _note = 'کلید ذخیره شد.');
  }

  List<Widget> _online() {
    return [
      TextField(
        controller: _key,
        obscureText: true,
        textDirection: TextDirection.ltr,
        decoration: const InputDecoration(
          labelText: 'کلید API گروک (gsk_...)',
          helperText: 'رایگان از console.groq.com؛ ممکن است VPN لازم باشد',
          border: OutlineInputBorder(),
          isDense: true,
        ),
      ),
      const SizedBox(height: 8),
      FilledButton.tonal(
        onPressed: _saveKey,
        child: const Text('ذخیره‌ی کلید'),
      ),
      if (_note.isNotEmpty) Text(_note),
    ];
  }

  List<Widget> _offline(Pipeline p) {
    return [
      TextField(
        controller: widget.url,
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
        onPressed: p.busy
            ? null
            : () => p.downloadModel(widget.url.text.trim()),
        icon: const Icon(Icons.download),
        label: const Text('دانلود مدل (فقط یک بار)'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('آنلاین (Groq)')),
            ButtonSegment(value: false, label: Text('آفلاین (Whisper)')),
          ],
          selected: {p.useOnline},
          onSelectionChanged: p.busy
              ? null
              : (s) {
                  p.useOnline = s.first;
                  p.refresh();
                },
        ),
        const SizedBox(height: 8),
        ...(p.useOnline ? _online() : _offline(p)),
      ],
    );
  }
}
