import pathlib, sys

out = {}
def get(p):
    return out.get(p) or pathlib.Path(p).read_text()

def rep(p, old, new):
    t = get(p)
    if t.count(old) != 1:
        sys.exit('STOP %s: %r' % (p, old[:50]))
    out[p] = t.replace(old, new)

def cut(p, start, end, new):
    t = get(p)
    a = t.find(start)
    b = t.find(end, a) if end else len(t)
    if a < 0 or b < 0:
        sys.exit('STOP %s: %r' % (p, start[:50]))
    out[p] = t[:a] + new + t[b:]

h = 'lib/home_page.dart'
rep(h, "import 'home_body.dart';", "import 'home_body.dart';\nimport 'photo_page.dart';\nimport 'settings_tab.dart';")
rep(h, "  final Pipeline _p = Pipeline();\n", "  final Pipeline _p = Pipeline();\n  int _tab = 0;\n")
rep(h, "      _p.loadVideo(path);", "      setState(() => _tab = 0);\n      _p.loadVideo(path);")
cut(h, "  @override\n  Widget build", None, """  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _p,
      builder: (context, _) => Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            Scaffold(
              appBar: AppBar(title: const Text('videoSub')),
              body: HomeBody(
                p: _p,
                onOpenPlayer: _openPlayer,
                onOpenProjects: _openProjects,
              ),
            ),
            const PhotoPage(),
            SettingsTab(p: _p, url: _url),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.movie), label: 'ویدیو'),
            NavigationDestination(icon: Icon(Icons.photo), label: 'عکس'),
            NavigationDestination(
              icon: Icon(Icons.settings),
              label: 'تنظیمات',
            ),
          ],
        ),
      ),
    );
  }
}
""")

f = 'lib/photo_page.dart'
rep(f, "import 'error_log.dart';", "import 'error_log.dart';\nimport 'frame_presets.dart';")
cut(f, "              Wrap(\n", "              Row(\n", """              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final r in kFrames)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(r.$1),
                          selected: _ratio == r.$2,
                          onSelected: (_) => setState(() => _ratio = r.$2),
                        ),
                      ),
                  ],
                ),
              ),
""")

f = 'lib/video_with_subtitles.dart'
rep(f, "import 'models.dart';", "import 'frame_presets.dart';\nimport 'models.dart';")
rep(f, "          aspectRatio: controller.value.aspectRatio,", "          aspectRatio: videoFrame.value ?? controller.value.aspectRatio,")
rep(f, "              ?custom,\n", "              ?custom,\n              videoFrame,\n              videoPad,\n")
rep(f, "        child: AspectRatio(\n", "        child: ListenableBuilder(\n          listenable: videoFrame,\n          builder: (context, _) => AspectRatio(\n")
rep(f, "          ),\n        ),\n      ),\n    );\n  }\n}", "          ),\n        ),\n        ),\n      ),\n    );\n  }\n}")
rep(f, "                  VideoPlayer(controller),\n", """                  Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black,
                      child: FittedBox(
                        fit: videoPad.value ? BoxFit.contain : BoxFit.cover,
                        clipBehavior: Clip.hardEdge,
                        child: SizedBox.fromSize(
                          size: controller.value.size,
                          child: VideoPlayer(controller),
                        ),
                      ),
                    ),
                  ),
""")

f = 'lib/player_page.dart'
rep(f, "import 'srt_share.dart';", "import 'frame_presets.dart';\nimport 'srt_share.dart';")
rep(f, "          IconButton(\n            onPressed: _export,", """          IconButton(
            onPressed: () => showFramePicker(context),
            icon: const Icon(Icons.aspect_ratio),
          ),
          IconButton(
            onPressed: _export,""")

f = 'lib/export_job.dart'
rep(f, "import 'export_quality.dart';", "import 'export_quality.dart';\nimport 'frame_presets.dart';")
cut(f, "      final f = math.min(1.0", "      final tmp = await", """      final ratio = videoFrame.value;
      final pad = videoPad.value;
      var cw = size.width;
      var ch = size.height;
      if (ratio != null) {
        // Crop shrinks the longer side; padding grows the shorter one.
        if ((size.width / size.height > ratio) != pad) {
          cw = size.height * ratio;
        } else {
          ch = size.width / ratio;
        }
      }
      final f = math.min(1.0, quality.maxSide / math.max(cw, ch));
      final ow = (cw * f / 2).round() * 2;
      final oh = (ch * f / 2).round() * 2;
""")
rep(f, "        height: oh,\n", "        height: oh,\n        pad: pad,\n")

f = 'lib/video_exporter.dart'
rep(f, "  required int height,\n", "  required int height,\n  required bool pad,\n")
cut(f, "  final filter = ", "  final hw = ", """  final fit = pad
      ? 'scale=$width:$height:force_original_aspect_ratio=decrease,'
          'pad=$width:$height:(ow-iw)/2:(oh-ih)/2'
      : 'scale=$width:$height:force_original_aspect_ratio=increase,'
          'crop=$width:$height';
  final filter = '[0:v]$fit,setsar=1[b];'
      '[b][1:v]overlay=0:0:eof_action=pass[v]';
""")

for p, t in out.items():
    pathlib.Path(p).write_text(t)
d = list(pathlib.Path('.').rglob('VIDEOSUB_DOCS.md'))
if d:
    d[0].write_text(d[0].read_text() + "\n## ۲۵. گام ۲۵ (VS25)\n\n- سه صفحه با نوار پایین (settings_tab.dart) و انتخاب اندازه‌ی عکس و ویدیو (frame_presets.dart).\n")
print('OK')
