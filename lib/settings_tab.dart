import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'engine_panel.dart';
import 'error_log.dart';
import 'glossary_page.dart';
import 'image_engine_panel.dart';
import 'pipeline.dart';
import 'user_fonts.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key, required this.p, required this.url});

  final Pipeline p;
  final TextEditingController url;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('تم برنامه'),
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < kThemes.length; i++)
                ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: kThemes[i].seed),
                  label: Text(kThemes[i].name),
                  selected: themeIndex.value == i,
                  onSelected: (_) => setTheme(i),
                ),
            ],
          ),
          const Divider(height: 32),
          const Text('موتور تشخیص گفتار'),
          EnginePanel(p: p, url: url),
          const Divider(height: 32),
          const Text('ساخت عکس با هوش مصنوعی'),
          const ImageEnginePanel(),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.menu_book),
            title: const Text('واژه‌نامه'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const GlossaryPage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.font_download),
            title: const Text('افزودن فونت (ttf یا otf)'),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                final name = await addUserFont();
                if (name != null) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('فونت $name اضافه شد.')),
                  );
                }
              } catch (e) {
                messenger.showSnackBar(SnackBar(content: Text('خطا: $e')));
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.bug_report),
            title: const Text('ارسال گزارش خطا'),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              if (!await shareErrorLog()) {
                messenger.showSnackBar(
                  const SnackBar(content: Text('هنوز خطایی ثبت نشده.')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
