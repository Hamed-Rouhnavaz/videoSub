import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'error_log.dart';
import 'home_page.dart';
import 'user_fonts.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorLog();
  await loadTheme();
  await loadUserFonts();
  runApp(const VideoSubApp());
}

class VideoSubApp extends StatelessWidget {
  const VideoSubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: themeIndex,
      builder: (context, i, _) => MaterialApp(
        title: 'videoSub',
        debugShowCheckedModeBanner: false,
        theme: kThemes[i].data,
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const HomePage(),
      ),
    );
  }
}
