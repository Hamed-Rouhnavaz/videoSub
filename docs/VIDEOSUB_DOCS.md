# مستندات اپ videoSub

نسخه‌ی سند: ۱ | نام فنی: video_sub | شناسه‌ی اپ اندروید: com.videosub.video_sub

## ۰. این سند چیست؟

شرح اپ videoSub: هدف، فناوری، روش ساخت و انتشار، قواعد توسعه، مشکلات شناخته‌شده و کارهای باز. منبع حقیقت، کد داخل ریپو (ریپوی خصوصی videoSub، شاخه‌ی main) است. اگر بین این سند و کد اختلافی بود، کد درست است. فایل docs/CODE_SNAPSHOT.txt کل کد را در یک فایل متنی نگه می‌دارد (دستور ساختنش در بخش ۵).

## ۱. هدف

اپ اندرویدی برای ساخت خودکار زیرنویس فارسی روی ویدیو، شبیه اپ Captiono، با این امکانات هدف:

- ساخت زیرنویس خودکار فارسی از صدای ویدیو
- ویرایش متن و زمان‌بندی زیرنویس، خروجی SRT
- استایل‌دهی زیرنویس (فونت، رنگ، پس‌زمینه، موقعیت) و سوزاندن روی ویدیو
- بریدن ویدیو (trim) و حذف نویز صدا
- ترجمه‌ی زیرنویس

تصمیم‌ها: اول رایگان و کاملاً آفلاین (پردازش روی خود گوشی، بدون سرور و بدون اینترنت). یک حالت سریع آنلاین اختیاری (Whisper روی Groq) شاید بعداً اضافه شود. مدل تشخیص گفتار داخل APK نمی‌رود و در اولین اجرا دانلود می‌شود. تشخیص گفتار با Whisper (حداقل مدل small؛ مدل‌های tiny و base برای فارسی ضعیف‌اند).

## ۲. فناوری و ابزارها

- Flutter 3.47.9 (کانال stable) و Dart 3.13.7؛ فقط اندروید (پوشه‌ی android).
- android/app/build.gradle.kts: جاوا ۱۷، minSdk حداقل ۲۴، خواندن امضای release از android/key.properties.
- ساخت فقط برای معماری arm64 (flutter build apk --release --target-platform android-arm64).
- محیط توسعه: GitHub Codespaces (بدون نصب چیزی روی کامپیوتر). Commit و Sync از بخش گرافیکی Source Control یا ترمینال.
- ساخت و تحویل: GitHub Actions یک APK امضاشده می‌سازد و در Releases ریپو می‌گذارد.
- بسته‌های بومی (FFmpeg و Whisper) هر کدام در یک گام جدا اضافه می‌شوند تا اگر ساخت خطا داد، مقصر مشخص باشد.

## ۳. ساخت، امضا و انتشار

روزمره: ۱) ویرایش کد در Codespaces ۲) flutter analyze باید No issues found بدهد ۳) Commit و Push (پیام commit انگلیسی) ۴) هر push روی main یک ساخت در تب Actions شروع می‌کند ۵) با تیک سبز، فایل videosub.apk در Releases (ساخت‌هایی به نام Build N) است ۶) با مرورگر گوشی دانلود و روی نسخه‌ی قبلی نصب می‌شود.

فایل ربات: .github/workflows/build-apk.yml (روی push به main و اجرای دستی؛ Java 17، Flutter 3.47.9، ساخت کلید از Secrets، ساخت APK با حداکثر ۳ بار تلاش، انتشار Release).

امضا: کلید JKS با نام مستعار videosub یک‌بار ساخته شده (در home کدسپیس، بیرون از پروژه). چهار Secret در Settings ← Secrets and variables ← Actions: KEYSTORE_BASE64، KEYSTORE_PASSWORD، KEY_ALIAS، KEY_PASSWORD. فایل‌های key.properties و jks هرگز Commit نشوند. متن base64 کلید (در یک خط، بدون فاصله و Enter اضافه) و رمز را بیرون از گیت‌هاب در جای امن نگه دارید. اگر کلید یا رمز گم شود، هیچ نسخه‌ی جدیدی روی نسخه‌ی نصب‌شده آپدیت نمی‌شود.

## ۴. قواعد توسعه

۱. صاحب پروژه برنامه‌نویس نیست: دستورها گام‌به‌گام، قابل‌کپی و با «نشانه‌ی درستی». تغییرها کوچک و قابل آزمایش.
۲. فایل‌های جدید با cat و heredoc (برای متن‌های بلند، در ویرایشگر Codespaces چسبانده شود)؛ تغییر فایل‌های موجود با اسکریپت پایتون ایمن (جای‌گزینی با شمارش دقیق و توقف در صورت ناجور بودن، idempotent).
۳. دستور flutter analyze و پیام commit هرکدام در کادر کد جداگانه. پیام commit انگلیسی.
۴. هر فایلی که باید در ریپو کپی شود در یک بلوک کد واحد داده شود. داخل فایل md سه‌بک‌تیک نگذارید (کد را با چهار فاصله تورفتگی بنویسید).
۵. همه‌ی متن‌های رابط فارسی و راست‌به‌چپ.
۶. بسته‌ی جدید فقط اگر واقعاً لازم است، و قبلش API نسخه‌ی فعلی از مستندات رسمی بررسی شود. نسخه‌ی تازه‌منتشرشده را پین نکنید. حداقل minSdk و نسخه‌ی NDK بسته با پروژه چک شود.
۷. هر بسته‌ی بومی در یک گام جدا اضافه شود و بعدش APK ساخته و روی گوشی آزمایش شود.
۸. بعد از هر گام این سند و docs/CODE_SNAPSHOT.txt به‌روز شوند، و بعد Commit و Push.
۹. Column داخل Row یا bottomNavigationBar باید mainAxisSize.min داشته باشد.
۱۰. هیچ کلید یا رمزی داخل ریپو نرود.

## ۵. عکس فوری کد

    mkdir -p docs
    ls lib > docs/FILE_LIST.txt
    { echo '# pubspec.yaml'; cat pubspec.yaml; echo; echo '# build-apk.yml'; cat .github/workflows/build-apk.yml; echo; echo '# android/app/build.gradle.kts'; cat android/app/build.gradle.kts; echo; echo '# AndroidManifest.xml'; cat android/app/src/main/AndroidManifest.xml; for f in $(find android/app/src/main/kotlin -name '*.kt' 2>/dev/null | sort); do echo; echo "# $f"; cat "$f"; done; for f in $(find lib -name '*.dart' | sort); do echo; echo "# ===== $f ====="; cat "$f"; done; } > docs/CODE_SNAPSHOT.txt
    wc -l docs/CODE_SNAPSHOT.txt

## ۶. مشکلات شناخته‌شده و نکات

- خطای ساخت «Failed to read key ... from store»: یکی از چهار Secret اشتباه یا ناقص ذخیره شده (فاصله یا خط اضافه، alias اشتباه، base64 ناقص). همه را دوباره ذخیره کنید. base64 را با دستور base64 -w 0 در یک فایل بریزید و کامل کپی کنید. بعد در Actions گزینه‌ی Re-run all jobs را بزنید.
- تلاش مجدد برای خطای خود کد فایده ندارد. اولین خطای «e:» یا بخش «What went wrong» لاگ را بخوانید.
- Paste متن بلند در ترمینال Codespaces ممکن است متن را خراب کند؛ فایل‌های بلند را در ویرایشگر بچسبانید.
- خطای ساخت «License for package NDK ... not accepted» (مثلاً از بسته‌ی whisper_wrapper که NDK 29 می‌خواهد): در workflow مرحله‌ی «Accept Android licenses and install NDK 29» لایسنس‌ها را تأیید و NDK را نصب می‌کند. اگر بسته‌ی دیگری نسخه‌ی NDK دیگری خواست، همان‌جا اضافه شود.
- پیش‌نمایش وب نیست؛ آزمایش واقعی فقط با APK روی گوشی.

## ۷. کارهای باز

- گام ۹: اضافه کردن Whisper و آزمایش تبدیل صدا به متن روی گوشی (سرعت و دقت فارسی).
- بعد از آن: رابط کاربری، ویرایش زیرنویس، SRT، استایل و سوزاندن، بریدن ویدیو، حذف نویز، ترجمه.
- طرح جایگزین اگر whisper.cpp در ساخت گیر کرد: sherpa_onnx.

## ۸. تاریخچه‌ی گام‌ها

۱. ریپوی خصوصی videoSub، Codespace، نصب Flutter 3.47.9، اسکلت پروژه (شناسه‌ی com.videosub.video_sub).
۲. کلید امضای جدید، چهار Secret، workflow ساخت APK و تنظیم امضا در Gradle. اولین ساخت به‌خاطر مشکل در Secretها شکست خورد و بعد از ذخیره‌ی دوباره‌ی آن‌ها ساخت امضاشده موفق شد و اپ خالی روی گوشی نصب شد.
۳. ساخت این سند.
۴. افزودن FFmpeg (ffmpeg_kit_flutter_new_min نسخه‌ی 3.6.2، به‌همراه file_selector 1.0.4 و path_provider) و یک صفحه‌ی آزمایشی که صدای ویدیو را به WAV تک‌کاناله ۱۶ کیلوهرتز تبدیل می‌کند. آزمایش روی گوشی موفق بود.
## ۹. وضعیت فعلی (گام ۱۰: زیرنویس روی ویدیو)

- روش کار: همه‌ی فایل‌ها با ترمینال ساخته می‌شوند (cat و heredoc، هر فایل یک دستور کوتاه). ذخیره و ارسال با bash tool/ship.sh "پیام commit" (تحلیل، عکس فوری کد، commit و push).
- ساختار lib: main و home_page و home_body (صفحه‌ی اصلی)، pipeline و pipeline_setup و pipeline_run و pipeline_text (وضعیت و منطق)، audio_extractor و audio_chunker و chunk_planner و frame_analysis و wav_utils (صدا و سکوت‌یاب)، whisper_engine و model_downloader (تشخیص گفتار و دانلود مدل)، models (رابط SpeechEngine)، player_page و video_with_subtitles و subtitle_overlay و segment_list و edit_dialog و time_stepper (نمایش و ویرایش زیرنویس روی ویدیو).
- تشخیص گفتار پشت رابط SpeechEngine است تا بعداً موتور Groq اضافه شود. صدا با سکوت‌یاب به تکه‌های حداکثر ۲۵ ثانیه شکسته می‌شود.
- زیرنویس با video_player و یک لایه‌ی Flutter روی ویدیو نمایش داده می‌شود و با لمس قابل ویرایش است (متن، زمان شروع و پایان، حذف). این فقط پیش‌نمایش داخل اپ است.
- نتیجه‌ی آزمایش Whisper small روی گوشی: حدود ۱۰ برابر مدت صدا و دقت فارسی پایین. مدل ۴۶۶ مگابایتی با HttpClient خودمان (و VPN) دانلود می‌شود؛ انتخاب فایل مدل از My Files جواب نداد.
- کارهای بعدی: ۱) خروجی ویدیو با زیرنویس سوخته (اول بررسی FFmpeg برای فونت و حروف‌چینی فارسی) ۲) ذخیره‌ی SRT ۳) موتور Groq با کلید خود کاربر ۴) استایل زیرنویس، بریدن، حذف نویز، ترجمه.

## ۱۰. گام ۱۱: استایل زیرنویس

- استایل زیرنویس (فونت، اندازه، ضخامت، دورخط، رنگ متن، رنگ و شفافیت پس‌زمینه، ارتفاع) در lib/subtitle_style.dart نگه‌داری می‌شود و با پیش‌نمایش زنده روی ویدیو (دکمه‌ی پالت در صفحه‌ی پخش و فایل style_sheet.dart) تغییر می‌کند.
- اندازه و ارتفاع نسبت به عرض و ارتفاع ویدیو ذخیره می‌شوند تا پیش‌نمایش و خروجی نهایی یکسان باشند. زیرنویس و بعداً استیکرها را خود Flutter می‌کشد (subtitle_text.dart)، نه FFmpeg؛ برای خروجی، هر لایه به PNG شفاف تبدیل و با FFmpeg روی ویدیو گذاشته می‌شود.
- فونت‌ها (Vazirmatn، Lalezar، Noto Naskh Arabic، Cairo، مجوز OFL) با tool/fetch_fonts.py از مخزن google/fonts در assets/fonts دانلود می‌شوند. tool/apply_fonts.py فهرست موفق‌ها را در pubspec.yaml (بین نشانه‌های fonts-begin و fonts-end) و lib/font_catalog.dart می‌نویسد. فونت جدید با اضافه کردن یک خط به FONTS در fetch_fonts.py و اجرای دوباره‌ی دو اسکریپت اضافه می‌شود.
- کارهای بعدی: ۱) استیکر (اموجی و تصویر، جابه‌جایی با انگشت، بازه‌ی زمانی) ۲) خروجی ویدیو با زیرنویس و استیکر سوخته ۳) موتور Groq ۴) ذخیره‌ی SRT، بریدن، حذف نویز، ترجمه.
