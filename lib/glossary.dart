import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'find_replace.dart';
import 'models.dart';

class GlossaryEntry {
  const GlossaryEntry(this.term, [this.wrong = '']);

  /// The correct spelling.
  final String term;

  /// A common wrong spelling that is fixed automatically (optional).
  final String wrong;

  Map<String, String> toJson() => {'t': term, 'w': wrong};

  static GlossaryEntry fromJson(Map<String, dynamic> m) {
    return GlossaryEntry(m['t'] as String, (m['w'] as String?) ?? '');
  }
}

class GlossaryStore {
  static const String _key = 'glossary_v1';

  static Future<List<GlossaryEntry>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final list = json.decode(raw) as List<dynamic>;
      return [
        for (final m in list) GlossaryEntry.fromJson(m as Map<String, dynamic>),
      ];
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<GlossaryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final data = [for (final e in entries) e.toJson()];
    await prefs.setString(_key, json.encode(data));
  }
}

/// Text that guides the speech model towards these spellings.
String buildGlossaryPrompt(List<GlossaryEntry> entries) {
  final b = StringBuffer('واژه‌های مهم: ');
  var any = false;
  for (final e in entries) {
    final t = e.term.trim();
    if (t.isEmpty) continue;
    if (b.length + t.length > 400) break;
    if (any) b.write('، ');
    b.write(t);
    any = true;
  }
  return any ? b.toString() : '';
}

/// Fixes the known wrong spellings in freshly recognised subtitles.
void applyGlossary(List<SubtitleSegment> segs, List<GlossaryEntry> entries) {
  for (final e in entries) {
    final wrong = e.wrong.trim();
    final term = e.term.trim();
    if (wrong.isEmpty || term.isEmpty) continue;
    replaceAllText(segs, wrong, term);
  }
}
