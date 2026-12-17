import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTheme {
  const AppTheme(this.name, this.seed, this.brightness);

  final String name;
  final Color seed;
  final Brightness brightness;

  ThemeData get data {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    const size = Size(64, 52);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Vazirmatn',
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: size, shape: shape),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: size, shape: shape),
      ),
    );
  }
}

const kThemes = [
  AppTheme('شب بنفش', Color(0xFF7C4DFF), Brightness.dark),
  AppTheme('طلایی', Color(0xFFD4A017), Brightness.dark),
  AppTheme('اقیانوس', Color(0xFF0288D1), Brightness.dark),
  AppTheme('رز', Color(0xFFD81B60), Brightness.light),
  AppTheme('فیروزه‌ای', Color(0xFF00897B), Brightness.light),
];

final ValueNotifier<int> themeIndex = ValueNotifier(0);

Future<void> loadTheme() async {
  final prefs = await SharedPreferences.getInstance();
  final i = prefs.getInt('app_theme') ?? 0;
  themeIndex.value = i.clamp(0, kThemes.length - 1);
}

Future<void> setTheme(int i) async {
  themeIndex.value = i;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt('app_theme', i);
}
