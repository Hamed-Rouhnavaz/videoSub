import re

raw = open("tool/fonts_ok.txt", encoding="utf-8").read().splitlines()
rows = [line.split("|") for line in raw if line.strip()]

text = open("pubspec.yaml", encoding="utf-8").read()
text = re.sub(r"  # fonts-begin.*?  # fonts-end\n", "", text, flags=re.S)
if rows:
    block = ["  # fonts-begin", "  fonts:"]
    for fam, _ in rows:
        block += [
            "    - family: " + fam,
            "      fonts:",
            "        - asset: assets/fonts/" + fam + ".ttf",
        ]
    block.append("  # fonts-end")
    anchor = "  uses-material-design: true\n"
    if text.count(anchor) != 1:
        raise SystemExit("STOP: anchor not found exactly once in pubspec.yaml")
    text = text.replace(anchor, anchor + "\n".join(block) + "\n")
open("pubspec.yaml", "w", encoding="utf-8").write(text)

lines = [
    "class FontChoice {",
    "  const FontChoice(this.family, this.label);",
    "",
    "  final String? family;",
    "  final String label;",
    "}",
    "",
    "const List<FontChoice> kFonts = [",
    "  FontChoice(null, 'پیش‌فرض'),",
]
for fam, label in rows:
    lines.append("  FontChoice('" + fam + "', '" + label + "'),")
lines.append("];")
open("lib/font_catalog.dart", "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("OK:", [r[0] for r in rows])
