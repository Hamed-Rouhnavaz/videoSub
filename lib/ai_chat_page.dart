import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import 'ai_chat_service.dart';

const List<String> _kStarters = [
  'ایده برای استوری اینستاگرام',
  'کپشن برای پست معرفی محصول',
  'ایده‌ی کاور برای ریلز',
];

class AiChatPage extends StatefulWidget {
  const AiChatPage({super.key, this.attach});

  final String? attach;

  @override
  State<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends State<AiChatPage> {
  final TextEditingController _text = TextEditingController();
  final ScrollController _scroll = ScrollController();
  String? _pending;

  @override
  void initState() {
    super.initState();
    _pending = widget.attach;
    aiChat.addListener(_changed);
  }

  @override
  void dispose() {
    aiChat.removeListener(_changed);
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  void _send([String? preset]) {
    final t = preset ?? _text.text;
    if (preset == null) _text.clear();
    final img = _pending;
    setState(() => _pending = null);
    aiChat.send(t, image: img);
  }

  Future<void> _pickImage() async {
    const group = XTypeGroup(label: 'عکس', mimeTypes: ['image/*']);
    final f = await openFile(acceptedTypeGroups: [group]);
    if (f == null || !mounted) return;
    setState(() => _pending = f.path);
  }

  Widget _bubble(BuildContext context, ChatMsg m) {
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: m.mine
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        decoration: BoxDecoration(
          color: m.mine ? cs.primaryContainer : cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.image != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(m.image!),
                    height: 140,
                    cacheHeight: 280,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) =>
                        const Icon(Icons.broken_image),
                  ),
                ),
              ),
            SelectableText(
              m.text,
              style: TextStyle(
                color: m.mine ? cs.onPrimaryContainer : cs.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.forum_outlined, size: 48),
            const SizedBox(height: 12),
            const Text(
              'با دستیار حرف بزن؛ برای ایده، کپشن و طراحی استوری و پست. می‌توانی عکس هم بفرستی.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in _kStarters)
                  ActionChip(label: Text(s), onPressed: () => _send(s)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = aiChat.busy;
    return Scaffold(
      appBar: AppBar(
        title: const Text('دستیار'),
        actions: [
          IconButton(
            tooltip: 'گفتگوی تازه',
            onPressed: aiChat.messages.isEmpty ? null : aiChat.clear,
            icon: const Icon(Icons.delete_sweep),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: aiChat.messages.isEmpty
                ? _empty()
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: aiChat.messages.length,
                    itemBuilder: (context, i) =>
                        _bubble(context, aiChat.messages[i]),
                  ),
          ),
          if (busy) const LinearProgressIndicator(),
          if (aiChat.error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Text(
                aiChat.error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (_pending != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.file(
                      File(_pending!),
                      height: 56,
                      width: 56,
                      cacheWidth: 112,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) =>
                          const Icon(Icons.broken_image),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'عکس همراه پیام می‌رود',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    tooltip: 'برداشتن عکس',
                    onPressed: () => setState(() => _pending = null),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'افزودن عکس',
                    onPressed: busy ? null : _pickImage,
                    icon: const Icon(Icons.add_photo_alternate),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _text,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'بنویس...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: busy ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
