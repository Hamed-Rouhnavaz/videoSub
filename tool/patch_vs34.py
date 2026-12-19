import pathlib, sys

out = {}
def get(p):
    return out.get(p) or pathlib.Path(p).read_text()

def rep(p, old, new):
    t = get(p)
    if t.count(old) != 1:
        sys.exit('STOP %s: %r' % (p, old[:50]))
    out[p] = t.replace(old, new)

def between(p, start, end, new):
    t = get(p)
    if t.count(start) != 1 or t.count(end) != 1:
        sys.exit('STOP %s: %r' % (p, start[:50]))
    a = t.index(start)
    b = t.index(end)
    if b < a:
        sys.exit('STOP order %s' % p)
    out[p] = t[:a] + new + t[b:]

s = 'lib/ai_chat_service.dart'
if 'chat_image.dart' in get(s):
    sys.exit('already applied')
rep(s, "import 'api_key_store.dart';", "import 'api_key_store.dart';\nimport 'chat_image.dart';")
rep(s, "  const ChatMsg(this.mine, this.text);\n\n  final bool mine;\n  final String text;\n",
    "  const ChatMsg(this.mine, this.text, {this.image});\n\n  final bool mine;\n  final String text;\n  final String? image;\n")
rep(s, "const String _kChatSystem =", "const List<String> _kVisionModels = ['qwen/qwen3.8-27b'];\n\nconst String _kChatSystem =")
rep(s, "    'asterisks, no tables.';", "    'asterisks, no tables. When the user sends a photo, look at it carefully '\n    'and base your ideas on what you really see in it.';")
rep(s, "  List<String>? _alive;\n", "")
rep(s, "  Future<void> send(String text) async {\n    final t = text.trim();\n    if (t.isEmpty || busy) return;\n    messages.add(ChatMsg(true, t));\n",
    "  Future<void> send(String text, {String? image}) async {\n    final t = text.trim();\n    if ((t.isEmpty && image == null) || busy) return;\n    final shown = t.isEmpty ? 'این عکس را ببین و ایده بده.' : t;\n    messages.add(ChatMsg(true, shown, image: image));\n")
between(s, "  /// Keeps only the models that Groq still lists", "    var why = '';\n    String? fatal;\n", """  Set<String>? _ids;

  /// Model ids that Groq lists right now (null when the list is unavailable).
  Future<Set<String>?> _liveIds(String key) async {
    if (_ids != null) return _ids;
    try {
      final res = await http
          .get(
            Uri.parse(_kModelsUrl),
            headers: {'Authorization': 'Bearer $key'},
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final m = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        _ids = (m['data'] as List)
            .map((e) => (e as Map)['id'])
            .whereType<String>()
            .toSet();
      }
    } catch (_) {
      // no list: use the default models
    }
    return _ids;
  }

  /// Keeps only the wanted models that Groq still lists, so a retired model
  /// is skipped instead of breaking the chat.
  Future<List<String>> _pick(String key, List<String> wanted) async {
    final ids = await _liveIds(key);
    if (ids == null) return wanted;
    final alive = wanted.where(ids.contains).toList();
    return alive.isEmpty ? wanted : alive;
  }

  Future<String> _ask() async {
    final key = await ApiKeyStore.load();
    if (key.isEmpty) {
      throw Exception('اول کلید Groq را در تنظیمات ذخیره کن.');
    }
    final recent = messages.length > 12
        ? messages.sublist(messages.length - 12)
        : messages;
    var lastImage = -1;
    for (var i = 0; i < recent.length; i++) {
      if (recent[i].image != null) lastImage = i;
    }
    final body = <Map<String, dynamic>>[
      {'role': 'system', 'content': _kChatSystem},
    ];
    for (var i = 0; i < recent.length; i++) {
      final m = recent[i];
      final role = m.mine ? 'user' : 'assistant';
      if (i == lastImage) {
        String url;
        try {
          url = await chatImageDataUrl(m.image!);
        } catch (_) {
          throw Exception('عکس خوانده نشد؛ دوباره انتخابش کن.');
        }
        body.add({
          'role': role,
          'content': [
            {'type': 'text', 'text': m.text},
            {
              'type': 'image_url',
              'image_url': {'url': url},
            },
          ],
        });
      } else {
        body.add({
          'role': role,
          'content': m.image == null ? m.text : '[photo] ${m.text}',
        });
      }
    }
    final wanted = lastImage >= 0 ? _kVisionModels : _kChatModels;
""")
rep(s, "    for (final model in await _models(key)) {", "    for (final model in await _pick(key, wanted)) {")

a = 'lib/ai_chat_page.dart'
rep(a, "import 'package:flutter/material.dart';\n\nimport 'ai_chat_service.dart';",
    "import 'dart:io';\n\nimport 'package:file_selector/file_selector.dart';\nimport 'package:flutter/material.dart';\n\nimport 'ai_chat_service.dart';")
rep(a, "  const AiChatPage({super.key});\n", "  const AiChatPage({super.key, this.attach});\n\n  final String? attach;\n")
rep(a, "  final ScrollController _scroll = ScrollController();\n\n  @override\n  void initState() {\n    super.initState();\n",
    "  final ScrollController _scroll = ScrollController();\n  String? _pending;\n\n  @override\n  void initState() {\n    super.initState();\n    _pending = widget.attach;\n")
rep(a, "    if (preset == null) _text.clear();\n    aiChat.send(t);\n  }\n",
    """    if (preset == null) _text.clear();
    final img = _pending;
    setState(() => _pending = null);
    aiChat.send(t, image: img);
  }

  Future<void> _pickImage() async {
    const group = XTypeGroup(label: 'عکس', mimeTypes: ['image/*']);
    final f = await openFile(acceptedTypeGroups: [group]);
    if (f == null || !mounted) return;
    setState(() => _pending = f.path);
  }
""")
rep(a, "        child: SelectableText(\n          m.text,\n          style: TextStyle(\n            color: m.mine ? cs.onPrimaryContainer : cs.onSurface,\n          ),\n        ),\n",
    """        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.image != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(m.image!),
                    height: 140,
                    cacheHeight: 280,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) =>
                        const Icon(Icons.broken_image),
                  ),
                ),
              ),
            SelectableText(
              m.text,
              style: TextStyle(
                color: m.mine ? cs.onPrimaryContainer : cs.onSurface,
              ),
            ),
          ],
        ),
""")
rep(a, "'با دستیار حرف بزن؛ برای ایده، کپشن و طراحی استوری و پست.'", "'با دستیار حرف بزن؛ برای ایده، کپشن و طراحی استوری و پست. می‌توانی عکس هم بفرستی.'")
rep(a, "          SafeArea(\n            top: false,\n", """          if (_pending != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.file(
                      File(_pending!),
                      height: 56,
                      width: 56,
                      cacheWidth: 112,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) =>
                          const Icon(Icons.broken_image),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'عکس همراه پیام می‌رود',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    tooltip: 'برداشتن عکس',
                    onPressed: () => setState(() => _pending = null),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
""")
rep(a, "                  Expanded(\n                    child: TextField(\n                      controller: _text,",
    "                  IconButton(\n                    tooltip: 'افزودن عکس',\n                    onPressed: busy ? null : _pickImage,\n                    icon: const Icon(Icons.add_photo_alternate),\n                  ),\n                  Expanded(\n                    child: TextField(\n                      controller: _text,")

p = 'lib/photo_page.dart'
rep(p, "      MaterialPageRoute<void>(builder: (_) => const AiChatPage()),\n",
    "      MaterialPageRoute<void>(\n        builder: (_) => AiChatPage(\n          attach: _slides.isEmpty ? null : _slide.path,\n        ),\n      ),\n")

d = 'docs/VIDEOSUB_DOCS.md'
rep(d, "آخرین به‌روزرسانی: VS33", "آخرین به‌روزرسانی: VS34")
rep(d, "فعلاً فقط متن؛ دیدن عکس و اجرای طرح روی اسلایدها در گام‌های بعدی.", "عکس هم می‌پذیرد (مدل بینا)؛ اجرای طرح روی اسلایدها در گام بعدی.")
out[d] = get(d).rstrip('\n') + """

## ۳۴. گام ۳۴ (VS34): دیدن عکس در دستیار

- chat_image.dart: chatImageDataUrl عکس را با عرض ۷۶۸ پیکسل کوچک می‌کند و به‌صورت data URL با فرمت PNG برمی‌گرداند (برای سقف حجم درخواست).
- ChatMsg یک فیلد image (مسیر عکس) دارد. فقط عکس آخرین پیام عکس‌دار در پنجره‌ی ۱۲ پیام آخر با هر درخواست فرستاده می‌شود؛ عکس‌های قدیمی‌تر به متن [photo] تبدیل می‌شوند. اگر عکسی در درخواست باشد، فقط مدل بینای qwen/qwen3.8-27b (حداکثر ۳ عکس در هر درخواست، طبق مستندات Groq) امتحان می‌شود؛ وگرنه مدل‌های متنی. هر دو دسته از فهرست زنده‌ی Groq فیلتر می‌شوند (_pick).
- ai_chat_page.dart: دکمه‌ی افزودن عکس کنار کادر متن، پیش‌نمایش عکس در انتظار ارسال و نمایش عکس در حباب. AiChatPage پارامتر attach دارد؛ دکمه‌ی «دستیار» در صفحه‌ی عکس عکس اسلاید فعلی را همراه می‌کند (فایل اصلی اسلاید، بدون کپشن و فیلتر).
- کار بعدی: «طراح» که از عکس و توضیح، طرح JSON (کپشن، فونت، رنگ، جای متن، فیلتر، اندازه) می‌گیرد و روی اسلایدها اجرا می‌کند.
"""
for path, t in out.items():
    pathlib.Path(path).write_text(t)
print('OK')
