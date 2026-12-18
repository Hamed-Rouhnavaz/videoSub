import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'font_catalog.dart';

Future<Directory> _dir() async {
  final base = await getApplicationDocumentsDirectory();
  final d = Directory('${base.path}/user_fonts');
  if (!d.existsSync()) d.createSync(recursive: true);
  return d;
}

Future<void> _register(File f) async {
  final name = f.uri.pathSegments.last.replaceAll(RegExp(r'\.[^.]*$'), '');
  final family = 'user_$name';
  if (kFonts.any((e) => e.family == family)) return;
  final bytes = await f.readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
  kFonts.add(FontChoice(family, name));
}

/// Loads the fonts the user added earlier. Call once at startup.
Future<void> loadUserFonts() async {
  for (final e in (await _dir()).listSync()) {
    if (e is! File) continue;
    try {
      await _register(e);
    } catch (_) {}
  }
}

/// Lets the user pick a .ttf or .otf file; returns its name or null.
Future<String?> addUserFont() async {
  const group = XTypeGroup(label: 'فونت', extensions: ['ttf', 'otf']);
  final picked = await openFile(acceptedTypeGroups: [group]);
  if (picked == null) return null;
  final dir = await _dir();
  final copy = await File(picked.path).copy('${dir.path}/${picked.name}');
  await _register(copy);
  return picked.name;
}
