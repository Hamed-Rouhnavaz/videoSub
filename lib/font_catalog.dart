class FontChoice {
  const FontChoice(this.family, this.label);

  final String? family;
  final String label;
}

const List<FontChoice> kFonts = [
  FontChoice(null, 'پیش‌فرض'),
  FontChoice('Vazirmatn', 'وزیرمتن'),
  FontChoice('Lalezar', 'لاله‌زار'),
  FontChoice('NotoNaskhArabic', 'نسخ'),
  FontChoice('Cairo', 'قاهره'),
];
