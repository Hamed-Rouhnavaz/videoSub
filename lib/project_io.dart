import 'dart:convert';
import 'dart:io';

import 'frame_presets.dart';
import 'models.dart';
import 'pipeline.dart';
import 'project_json.dart';
import 'project_store.dart';

String _ext(String path) {
  final dot = path.lastIndexOf('.');
  return dot > path.lastIndexOf('/') ? path.substring(dot) : '';
}

String _baseName(String path) {
  final name = path.split('/').last;
  final dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(0, dot) : name;
}

/// Saves the video, subtitles, stickers and style as a project.
Future<void> saveProject(Pipeline p) async {
  final video = p.videoPath;
  if (video == null) {
    throw const EngineException('ویدیویی برای ذخیره وجود ندارد.');
  }
  final id = p.projectId ?? DateTime.now().millisecondsSinceEpoch.toString();
  final dir = Directory('${(await projectsRoot()).path}/$id')
    ..createSync(recursive: true);

  final target = '${dir.path}/video${_ext(video)}';
  if (video != target) {
    await File(video).copy(target);
    p.videoPath = target;
  }
  final items = p.stickers.items;
  for (var i = 0; i < items.length; i++) {
    final src = items[i].imagePath;
    if (src == null || src.startsWith(dir.path)) continue;
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final dest = '${dir.path}/sticker_${stamp}_$i${_ext(src)}';
    await File(src).copy(dest);
    items[i].imagePath = dest;
  }

  p.projectId = id;
  p.projectName ??= _baseName(video);
  final data = <String, dynamic>{
    'version': 1,
    'id': id,
    'name': p.projectName,
    'savedAt': DateTime.now().toIso8601String(),
    'video': target.split('/').last,
    'segments': segmentsToJson(p.segments),
    'stickers': stickersToJson(items),
    'style': styleToJson(p.style),
    'trim': {'s': p.trimStartMs, 'e': p.trimEndMs},
    'frame': videoFrame.value,
    'pad': videoPad.value,
  };
  await File('${dir.path}/project.json').writeAsString(json.encode(data));
}

/// Loads a saved project into [p].
Future<void> loadProject(Pipeline p, String id) async {
  final dir = '${(await projectsRoot()).path}/$id';
  final raw = await File('$dir/project.json').readAsString();
  final m = json.decode(raw) as Map<String, dynamic>;
  final video = '$dir/${m['video']}';
  if (!File(video).existsSync()) {
    throw const EngineException('فایل ویدیوی پروژه پیدا نشد.');
  }
  p.projectId = id;
  p.projectName = m['name'] as String?;
  p.history.clear();
  p.videoPath = video;
  p.wavPath = null;
  final trim = m['trim'] as Map<String, dynamic>?;
  p.trimStartMs = (trim?['s'] as num?)?.toInt() ?? 0;
  p.trimEndMs = (trim?['e'] as num?)?.toInt();
  videoFrame.value = (m['frame'] as num?)?.toDouble();
  videoPad.value = m['pad'] as bool? ?? false;
  p.segments
    ..clear()
    ..addAll(segmentsFromJson(m['segments']));
  p.stickers.update(() {
    p.stickers.items
      ..clear()
      ..addAll(stickersFromJson(m['stickers'], dir));
    p.stickers.selected = null;
  });
  p.style.update(() => applyStyleJson(p.style, m['style']));
  p.status = 'پروژه باز شد. برای ادامه، «مشاهده و ویرایش روی ویدیو» را بزنید.';
  p.refresh();
}
