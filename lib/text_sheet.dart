import 'package:flutter/material.dart';

import 'color_swatches.dart';
import 'font_catalog.dart';
import 'sticker_item.dart';
import 'sticker_store.dart';

/// Edits the words, color and font of a text on the video.
Future<void> showTextSheet(
  BuildContext context,
  StickerStore store,
  StickerItem item,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: item.emoji,
                  decoration: const InputDecoration(labelText: 'متن'),
                  onChanged: (v) {
                    if (v.trim().isEmpty) return;
                    store.update(() => item.emoji = v.trim());
                  },
                ),
                const SizedBox(height: 16),
                ColorSwatches(
                  selected: Color(item.color),
                  onPick: (c) => store.update(() => item.color = c.toARGB32()),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final f in kFonts)
                      ChoiceChip(
                        label: Text(f.label),
                        selected: item.font == f.family,
                        onSelected: (_) =>
                            store.update(() => item.font = f.family),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
