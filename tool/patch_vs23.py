import pathlib, sys

edits = {}
def rep(path, old, new, count=1):
    edits.setdefault(path, []).append((old, new, count))

m = 'lib/main.dart'
rep(m, "import 'home_page.dart';", "import 'error_log.dart';\nimport 'home_page.dart';")
rep(m, "void main() => runApp(const VideoSubApp());",
"""void main() {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorLog();
  runApp(const VideoSubApp());
}""")

f = 'lib/pipeline_setup.dart'
rep(f, "import 'audio_extractor.dart';", "import 'audio_extractor.dart';\nimport 'error_log.dart';\nimport 'style_prefs.dart';")
rep(f, "    try {\n      final audio = await", "    try {\n      await applyDefaultStyle(style);\n      final audio = await")
rep(f, "    } on EngineException catch (e) {\n      end(e.toString());\n    } catch (e) {\n",
       "    } on EngineException catch (e) {\n      logError(e);\n      end(e.toString());\n    } catch (e, st) {\n      logError(e, st);\n", 2)

f = 'lib/pipeline_run.dart'
rep(f, "import 'audio_extractor.dart';", "import 'audio_extractor.dart';\nimport 'error_log.dart';")
rep(f, "    } on EngineException catch (e) {\n      end(e.toString());\n    } catch (e) {\n",
       "    } on EngineException catch (e) {\n      logError(e);\n      end(e.toString());\n    } catch (e, st) {\n      logError(e, st);\n")

f = 'lib/export_job.dart'
rep(f, "import 'background_keeper.dart';", "import 'background_keeper.dart';\nimport 'error_log.dart';")
rep(f, "  String info = '';\n", "  String info = '';\n  String? outPath;\n")
rep(f, "      await File(out).delete();\n", "      outPath = out;\n")
rep(f, "    } on EngineException catch (e) {\n      _set(e.toString(), 0);\n    } catch (e) {\n",
       "    } on EngineException catch (e) {\n      if (!cancelled) logError(e);\n      _set(e.toString(), 0);\n    } catch (e, st) {\n      logError(e, st);\n")

f = 'lib/export_dialog.dart'
rep(f, "import 'package:flutter/material.dart';\n", "import 'package:flutter/material.dart';\nimport 'package:share_plus/share_plus.dart';\n")
rep(f, "          actions: [\n", """          actions: [
            if (!job.running && job.outPath != null)
              TextButton.icon(
                onPressed: () => SharePlus.instance.share(
                  ShareParams(
                    files: [XFile(job.outPath!, mimeType: 'video/mp4')],
                  ),
                ),
                icon: const Icon(Icons.share),
                label: const Text('ارسال'),
              ),
""")

f = 'lib/style_sheet.dart'
rep(f, "import 'style_presets.dart';", "import 'style_prefs.dart';\nimport 'style_presets.dart';")
rep(f, "            const Text('قالب آماده'),", """            if (onReset == null)
              OutlinedButton.icon(
                onPressed: () async {
                  await saveDefaultStyle(style);
                  if (context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.push_pin),
                label: const Text('ذخیره به‌عنوان استایل پیش‌فرض'),
              ),
            const Text('قالب آماده'),""")

f = 'lib/player_page.dart'
rep(f, "import 'srt_share.dart';", "import 'srt_share.dart';\nimport 'timing_ops.dart';")
rep(f, "  void _onMenu(String v) {\n    switch (v) {\n", """  Future<void> _shift() async {
    await _vc.pause();
    if (!mounted) return;
    final ms = await showShiftDialog(context);
    if (ms == null || !mounted) return;
    widget.pipeline.history.save(copySegments(_segs));
    shiftSegments(_segs, ms);
    setState(() {});
  }

  void _fixTimings() {
    final before = copySegments(_segs);
    final n = fixTimings(_segs);
    if (n > 0) widget.pipeline.history.save(before);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$n زیرنویس مرتب شد.')),
    );
  }

  void _onMenu(String v) {
    switch (v) {
      case 'shift':
        _shift();
      case 'fix':
        _fixTimings();
""")
rep(f, "              PopupMenuItem(value: 'trim',", """              PopupMenuItem(value: 'shift', child: Text('جابه‌جایی همه‌ی زمان‌ها')),
              PopupMenuItem(value: 'fix', child: Text('رفع هم‌پوشانی')),
              PopupMenuItem(value: 'trim',""")

f = 'lib/home_body.dart'
rep(f, "import 'engine_panel.dart';", "import 'engine_panel.dart';\nimport 'error_log.dart';")
rep(f, "          const SizedBox(height: 16),\n          if (p.busy)", """          TextButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              if (!await shareErrorLog()) {
                messenger.showSnackBar(
                  const SnackBar(content: Text('هنوز خطایی ثبت نشده.')),
                );
              }
            },
            icon: const Icon(Icons.bug_report),
            label: const Text('ارسال گزارش خطا'),
          ),
          const SizedBox(height: 16),
          if (p.busy)""")

# check everything first, write only if all matches are right
out = {}
for path, items in edits.items():
    text = pathlib.Path(path).read_text()
    for old, new, count in items:
        if new in text:
            continue
        if text.count(old) != count:
            sys.exit('STOP %s: %r found %d' % (path, old[:50], text.count(old)))
        text = text.replace(old, new)
    out[path] = text
for path, text in out.items():
    pathlib.Path(path).write_text(text)

docs = list(pathlib.Path('.').rglob('VIDEOSUB_DOCS.md'))
if docs:
    d = docs[0].read_text()
    if 'VS23' not in d:
        docs[0].write_text(d + "\n## ۲۳. گام ۲۳ (VS23)\n\n- ارسال ویدیوی خروجی (export_dialog.dart)، استایل پیش‌فرض (style_prefs.dart)، جابه‌جایی زمان‌ها و رفع هم‌پوشانی (timing_ops.dart)، گزارش خطا (error_log.dart).\n- هنوز باز: متن آزاد روی ویدیو، کتابخانه‌ی استیکر، کشیدن زیرنویس با انگشت، انکودر libx264.\n")
print('OK')
