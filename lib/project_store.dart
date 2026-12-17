import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class ProjectInfo {
  const ProjectInfo(this.id, this.name, this.savedAt);

  final String id;
  final String name;
  final DateTime savedAt;

  String get savedLabel {
    String two(int n) => n.toString().padLeft(2, '0');
    final d = savedAt;
    return '${d.year}/${two(d.month)}/${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }
}

Future<Directory> projectsRoot() async {
  final base = await getApplicationDocumentsDirectory();
  final dir = Directory('${base.path}/projects');
  if (!dir.existsSync()) dir.createSync(recursive: true);
  return dir;
}

Future<List<ProjectInfo>> listProjects() async {
  final out = <ProjectInfo>[];
  for (final e in (await projectsRoot()).listSync()) {
    if (e is! Directory) continue;
    final f = File('${e.path}/project.json');
    if (!f.existsSync()) continue;
    try {
      final m = json.decode(await f.readAsString()) as Map<String, dynamic>;
      out.add(
        ProjectInfo(
          m['id'] as String,
          (m['name'] as String?) ?? 'پروژه',
          DateTime.parse(m['savedAt'] as String),
        ),
      );
    } catch (_) {
      continue;
    }
  }
  out.sort((a, b) => b.savedAt.compareTo(a.savedAt));
  return out;
}

Future<void> deleteProject(String id) async {
  final dir = Directory('${(await projectsRoot()).path}/$id');
  if (dir.existsSync()) dir.deleteSync(recursive: true);
}
