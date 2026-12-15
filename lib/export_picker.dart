import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'export_quality.dart';

const String _prefKey = 'export_quality';

/// Asks the user for the output quality and remembers the last choice.
Future<ExportQuality?> pickExportQuality(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString(_prefKey);
  final last = ExportQuality.values.firstWhere(
    (q) => q.name == saved,
    orElse: () => ExportQuality.medium,
  );
  if (!context.mounted) return null;

  final picked = await showDialog<ExportQuality>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('کیفیت خروجی'),
      children: [
        for (final q in ExportQuality.values)
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(q),
            child: ListTile(
              dense: true,
              title: Text(q.label),
              subtitle: Text(q.hint),
              trailing: q == last ? const Icon(Icons.check) : null,
            ),
          ),
      ],
    ),
  );
  if (picked != null) await prefs.setString(_prefKey, picked.name);
  return picked;
}
