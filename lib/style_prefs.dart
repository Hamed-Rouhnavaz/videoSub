import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'project_json.dart';
import 'subtitle_style.dart';

const _key = 'default_style_v1';

/// Remembers [style] as the starting look of new videos.
Future<void> saveDefaultStyle(SubtitleStyle style) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_key, json.encode(styleToJson(style)));
}

/// Puts the saved default (or the built-in look) into [style].
Future<void> applyDefaultStyle(SubtitleStyle style) async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_key);
  final data = raw == null ? styleToJson(SubtitleStyle()) : json.decode(raw);
  style.update(() => applyStyleJson(style, data));
}
