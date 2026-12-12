import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import 'emoji_picker.dart';
import 'sticker_item.dart';
import 'sticker_store.dart';

const Duration _defaultLength = Duration(seconds: 3);

Future<void> addEmojiSticker(
  BuildContext context,
  StickerStore store,
  Duration at,
) async {
  final emoji = await pickEmoji(context);
  if (emoji == null) return;
  store.add(StickerItem(emoji: emoji, start: at, end: at + _defaultLength));
}

Future<void> addImageSticker(StickerStore store, Duration at) async {
  const group = XTypeGroup(label: 'تصویر', mimeTypes: ['image/*']);
  final file = await openFile(acceptedTypeGroups: [group]);
  if (file == null) return;
  store.add(
    StickerItem(imagePath: file.path, start: at, end: at + _defaultLength),
  );
}
