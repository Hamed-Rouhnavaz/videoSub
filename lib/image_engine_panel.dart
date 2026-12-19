import 'package:flutter/material.dart';

import 'image_engine.dart';
import 'image_make.dart';

class ImageEnginePanel extends StatefulWidget {
  const ImageEnginePanel({super.key});

  @override
  State<ImageEnginePanel> createState() => _ImageEnginePanelState();
}

class _ImageEnginePanelState extends State<ImageEnginePanel> {
  final TextEditingController _id = TextEditingController();
  final TextEditingController _token = TextEditingController();
  String _note = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    CloudflareKeys.load().then((k) {
      if (!mounted) return;
      setState(() {
        _id.text = k.accountId;
        _token.text = k.token;
      });
    });
  }

  @override
  void dispose() {
    _id.dispose();
    _token.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await CloudflareKeys.save(_id.text, _token.text);
    if (mounted) setState(() => _note = 'کلیدها ذخیره شد.');
  }

  Future<void> _test() async {
    await _save();
    if (!mounted) return;
    setState(() {
      _busy = true;
      _note = 'در حال آزمایش...';
    });
    String result;
    try {
      final e = CloudflareEngine(_id.text.trim(), _token.text.trim());
      await e.generate('a red apple', 512, 512);
      result = 'اتصال درست است.';
    } catch (err) {
      result = 'خطا: ${err.toString().replaceFirst('Exception: ', '')}';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _note = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'رایگان از Cloudflare (Workers AI). بدون کلید، عکس با Pollinations ساخته می‌شود.',
          style: TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _id,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
            labelText: 'Account ID',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _token,
          obscureText: true,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
            labelText: 'API Token',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonal(
                onPressed: _busy ? null : _save,
                child: const Text('ذخیره'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: _busy ? null : _test,
                child: const Text('آزمایش اتصال'),
              ),
            ),
          ],
        ),
        if (_note.isNotEmpty) Text(_note),
      ],
    );
  }
}
