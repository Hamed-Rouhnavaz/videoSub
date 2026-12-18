import 'package:flutter/material.dart';

import 'logo_sticker.dart';
import 'sticker_actions.dart';
import 'sticker_editor.dart';
import 'sticker_store.dart';

class StickerTab extends StatelessWidget {
  const StickerTab({
    super.key,
    required this.store,
    required this.position,
    required this.total,
    required this.onSeek,
  });

  final StickerStore store;
  final Duration Function() position;
  final Duration total;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final sel = store.selected;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () =>
                        addEmojiSticker(context, store, position()),
                    icon: const Icon(Icons.emoji_emotions),
                    label: const Text('اموجی'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () => addImageSticker(store, position()),
                    icon: const Icon(Icons.image),
                    label: const Text('تصویر'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () => addLogoSticker(store, total),
                    onLongPress: () =>
                        addLogoSticker(store, total, change: true),
                    icon: const Icon(Icons.branding_watermark),
                    label: const Text('لوگو'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final s in store.items)
                    ChoiceChip(
                      label: Text(s.emoji ?? 'تصویر'),
                      selected: sel == s,
                      onSelected: (_) {
                        store.select(s);
                        onSeek(s.start + const Duration(milliseconds: 100));
                      },
                    ),
                ],
              ),
              if (sel != null)
                StickerEditor(store: store, item: sel, total: total),
            ],
          ),
        );
      },
    );
  }
}
