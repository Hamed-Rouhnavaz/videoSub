import os
import urllib.parse
import urllib.request

BASE = "https://raw.githubusercontent.com/google/fonts/main/ofl/"
FONTS = {
    "Vazirmatn": ("vazirmatn", "وزیرمتن", ["Vazirmatn[wght].ttf"]),
    "Lalezar": ("lalezar", "لاله‌زار", ["Lalezar-Regular.ttf"]),
    "NotoNaskhArabic": (
        "notonaskharabic",
        "نسخ",
        ["NotoNaskhArabic[wght].ttf", "NotoNaskhArabic-Regular.ttf"],
    ),
    "Cairo": (
        "cairo",
        "قاهره",
        ["Cairo[slnt,wght].ttf", "Cairo[wght].ttf", "Cairo-Regular.ttf"],
    ),
    "Inter": (
        "inter",
        "Inter (شبیه آیفون)",
        ["Inter[opsz,wght].ttf", "Inter[wght].ttf"],
    ),
    "NotoSansArabic": (
        "notosansarabic",
        "نوتو سنس",
        [
            "NotoSansArabic[wdth,wght].ttf",
            "NotoSansArabic[wght].ttf",
            "NotoSansArabic-Regular.ttf",
        ],
    ),
    "IBMPlexSansArabic": (
        "ibmplexsansarabic",
        "پلکس",
        ["IBMPlexSansArabic-Regular.ttf"],
    ),
}

os.makedirs("assets/fonts", exist_ok=True)
ok = []
for fam, (folder, label, names) in FONTS.items():
    for name in names:
        url = BASE + folder + "/" + urllib.parse.quote(name)
        try:
            data = urllib.request.urlopen(url, timeout=60).read()
        except Exception as e:
            print("MISS", fam, name, e)
            continue
        if len(data) < 20000:
            print("MISS", fam, name, "too small")
            continue
        with open("assets/fonts/" + fam + ".ttf", "wb") as out:
            out.write(data)
        ok.append(fam + "|" + label)
        print("OK  ", fam, name, len(data))
        break
    else:
        print("FAIL", fam)

with open("tool/fonts_ok.txt", "w", encoding="utf-8") as out:
    out.write("\n".join(ok))
