import 'package:flutter/material.dart';

import 'glossary.dart';

class GlossaryPage extends StatefulWidget {
  const GlossaryPage({super.key});

  @override
  State<GlossaryPage> createState() => _GlossaryPageState();
}

class _GlossaryPageState extends State<GlossaryPage> {
  List<GlossaryEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    GlossaryStore.load().then((v) {
      if (mounted) setState(() => _entries = v);
    });
  }

  Future<void> _edit(int? index) async {
    final current = index == null ? null : _entries[index];
    final term = TextEditingController(text: current?.term ?? '');
    final wrong = TextEditingController(text: current?.wrong ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(index == null ? 'افزودن واژه' : 'ویرایش واژه'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: term,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'نوشتار درست (مثلاً یک اسم)',
                ),
              ),
              TextField(
                controller: wrong,
                decoration: const InputDecoration(
                  labelText: 'غلط رایج که اصلاح شود (اختیاری)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    final t = term.text.trim();
    if (t.isEmpty) return;
    final entry = GlossaryEntry(t, wrong.text.trim());
    setState(() {
      if (index == null) {
        _entries.add(entry);
      } else {
        _entries[index] = entry;
      }
    });
    await GlossaryStore.save(_entries);
  }

  Future<void> _delete(int index) async {
    setState(() => _entries.removeAt(index));
    await GlossaryStore.save(_entries);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('واژه‌نامه')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(null),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'اسم‌ها و اصطلاحات ویدیو را اینجا بنویسید. موقع ساخت زیرنویس '
              'به مدل آنلاین داده می‌شوند و «غلط رایج» بعد از تشخیص خودکار '
              'اصلاح می‌شود.',
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _entries.length,
              itemBuilder: (context, i) {
                final e = _entries[i];
                return ListTile(
                  title: Text(e.term),
                  subtitle: e.wrong.isEmpty
                      ? null
                      : Text('غلط رایج: ${e.wrong}'),
                  onTap: () => _edit(i),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _delete(i),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
