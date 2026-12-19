import 'package:flutter/material.dart';

import 'ai_chat_page.dart';
import 'autosave.dart';
import 'home_body.dart';
import 'photo_page.dart';
import 'settings_tab.dart';
import 'pipeline.dart';
import 'pipeline_setup.dart';
import 'player_page.dart';
import 'projects_page.dart';
import 'share_receiver.dart';
import 'whisper_engine.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final Pipeline _p = Pipeline();
  int _tab = 0;
  late final Autosaver _autosaver = Autosaver(_p);
  final TextEditingController _url = TextEditingController(
    text: WhisperEngine.defaultModelUrl,
  );

  @override
  void initState() {
    super.initState();
    _autosaver.start();
    ShareReceiver.listen((path) {
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      setState(() => _tab = 0);
      _p.loadVideo(path);
    });
  }

  @override
  void dispose() {
    _autosaver.stop();
    _p.dispose();
    _url.dispose();
    super.dispose();
  }

  void _openPlayer() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => PlayerPage(pipeline: _p)));
  }

  void _openProjects() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => ProjectsPage(pipeline: _p)));
  }

  @override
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
            const AiChatPage(),
            SettingsTab(p: _p, url: _url),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.movie), label: 'ویدیو'),
            NavigationDestination(icon: Icon(Icons.photo), label: 'عکس'),
            NavigationDestination(icon: Icon(Icons.forum), label: 'دستیار'),
            NavigationDestination(icon: Icon(Icons.settings), label: 'تنظیمات'),
          ],
        ),
      ),
    );
  }
}
