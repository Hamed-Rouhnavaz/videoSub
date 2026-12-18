import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sticker_item.dart';
import 'sticker_store.dart';

/// Puts the saved logo on the whole video. When there is no saved logo,
/// or [change] is true, asks for a new image first.
Future<void> addLogoSticker(
  StickerStore store,
  Duration total, {
  bool change = false,
}) async {
  final prefs = await SharedPreferences.getInstance();
  var path = prefs.getString('logo_path');
  if (change || path == null || !File(path).existsSync()) {
    const group = XTypeGroup(label: 'لوگو', mimeTypes: ['image/*']);
    final file = await openFile(acceptedTypeGroups: [group]);
    if (file == null) return;
    path = file.path;
    await prefs.setString('logo_path', path);
  }
  store.add(
    StickerItem(
      imagePath: path,
      start: Duration.zero,
      end: total,
      cx: 0.88,
      cy: 0.08,
      size: 0.18,
    ),
  );
}
