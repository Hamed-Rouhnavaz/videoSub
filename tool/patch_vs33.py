import pathlib, sys

out = {}
def get(p):
    return out.get(p) or pathlib.Path(p).read_text()

def rep(p, old, new):
    t = get(p)
    if t.count(old) != 1:
        sys.exit('STOP %s: %r' % (p, old[:50]))
    out[p] = t.replace(old, new)

h = 'lib/home_page.dart'
if 'ai_chat_page.dart' in get(h):
    sys.exit('already applied')
rep(h, "import 'autosave.dart';", "import 'ai_chat_page.dart';\nimport 'autosave.dart';")
rep(h, "            const PhotoPage(),\n", "            const PhotoPage(),\n            const AiChatPage(),\n")
rep(h, "            NavigationDestination(icon: Icon(Icons.photo), label: 'عکس'),\n",
    "            NavigationDestination(icon: Icon(Icons.photo), label: 'عکس'),\n            NavigationDestination(icon: Icon(Icons.forum), label: 'دستیار'),\n")

p = 'lib/photo_page.dart'
rep(p, "import 'error_log.dart';", "import 'ai_chat_page.dart';\nimport 'error_log.dart';")
rep(p, "  Future<void> _ai() async {", """  void _assistant() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AiChatPage()),
    );
  }

  Future<void> _ai() async {""")
rep(p, "                    _btn(Icons.auto_awesome, 'هوش مصنوعی', _ai),\n",
    "                    _btn(Icons.auto_awesome, 'هوش مصنوعی', _ai),\n                    _btn(Icons.forum, 'دستیار', _assistant),\n")

d = 'docs/VIDEOSUB_DOCS.md'
rep(d, "آخرین به‌روزرسانی: VS31", "آخرین به‌روزرسانی: VS33")
rep(d, "- فونت دلخواه (ttf و otf) از تنظیمات؛",
    "- دستیار گفتگو (ai_chat_service.dart و ai_chat_page.dart): تب «دستیار» در نوار پایین و دکمه‌ی «دستیار» در صفحه‌ی عکس، با یک گفتگوی مشترک. فعلاً فقط متن؛ دیدن عکس و اجرای طرح روی اسلایدها در گام‌های بعدی.\n- فونت دلخواه (ttf و otf) از تنظیمات؛")
out[d] = get(d).rstrip('\n') + """

## ۳۳. گام ۳۳ (VS33): دستیار گفتگو

- ai_chat_service.dart: AiChat (ChangeNotifier) و نمونه‌ی سراسری aiChat؛ گفتگو در حافظه می‌ماند و با بستن اپ پاک می‌شود. فقط ۱۲ پیام آخر به مدل می‌رود. مدل‌ها به ترتیب openai/gpt-oss-120b و openai/gpt-oss-20b و qwen/qwen3.8-27b؛ قبل از اولین درخواست فهرست زنده‌ی Groq (GET /openai/v1/models) گرفته می‌شود و مدل‌های بسته‌شده کنار می‌روند. اگر فهرست نیامد، همان سه مدل امتحان می‌شوند. ۴۰۱ و ۴۲۹ پیام مشخص می‌دهند.
- ai_chat_page.dart: صفحه‌ی گفتگو (AiChatPage) که هم تب سوم نوار پایین است و هم از دکمه‌ی «دستیار» در صفحه‌ی عکس باز می‌شود؛ هر دو یک گفتگو را نشان می‌دهند.
- پرامپت سیستم: دستیار خلاق فارسی برای استوری و پست و کاور؛ متن ساده بدون مارک‌داون.
- کارهای بعدی: گذاشتن عکس در چت و دیدن آن (مدل بینا، مثل qwen/qwen3.8-27b؛ نام مدل بینا را قبل از ساخت از مستندات Groq چک کن)، «طراح» که طرح JSON را روی اسلایدها اجرا می‌کند، حذف پس‌زمینه.
"""
for path, t in out.items():
    pathlib.Path(path).write_text(t)
print('OK')
