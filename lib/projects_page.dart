import 'package:flutter/material.dart';

import 'pipeline.dart';
import 'player_page.dart';
import 'project_io.dart';
import 'project_store.dart';

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({super.key, required this.pipeline});

  final Pipeline pipeline;

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  late Future<List<ProjectInfo>> _future = listProjects();
  bool _opening = false;

  Future<void> _open(ProjectInfo info) async {
    setState(() => _opening = true);
    try {
      await loadProject(widget.pipeline, info.id);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PlayerPage(pipeline: widget.pipeline),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _opening = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در باز کردن پروژه: $e')),
      );
    }
  }

  Future<void> _delete(ProjectInfo info) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف پروژه'),
        content: Text('«${info.name}» و ویدیوی ذخیره‌شده‌اش حذف شود؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final p = widget.pipeline;
    if (p.projectId == info.id) {
      p.projectId = null;
      p.videoPath = null;
      p.segments.clear();
      p.stickers.clear();
      p.refresh();
    }
    await deleteProject(info.id);
    if (mounted) setState(() => _future = listProjects());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('پروژه‌های ذخیره‌شده')),
      body: _opening
          ? const Center(child: CircularProgressIndicator())
          : FutureBuilder<List<ProjectInfo>>(
              future: _future,
              builder: (context, snap) {
                final list = snap.data;
                if (list == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (list.isEmpty) {
                  return const Center(child: Text('هنوز پروژه‌ای ذخیره نشده.'));
                }
                return ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final info = list[i];
                    return ListTile(
                      title: Text(info.name),
                      subtitle: Text(info.savedLabel),
                      onTap: () => _open(info),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => _delete(info),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
