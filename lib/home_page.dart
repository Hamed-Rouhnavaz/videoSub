import 'package:flutter/material.dart';

import 'autosave.dart';
import 'home_body.dart';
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
  late final Autosaver _autosaver = Autosaver(_p);
  final TextEditingController _url =
      TextEditingController(text: WhisperEngine.defaultModelUrl);

  @override
  void initState() {
    super.initState();
    _autosaver.start();
    ShareReceiver.listen((path) {
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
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
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PlayerPage(pipeline: _p)),
    );
  }

  void _openProjects() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProjectsPage(pipeline: _p)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _p,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('videoSub')),
        body: HomeBody(
          p: _p,
          url: _url,
          onOpenPlayer: _openPlayer,
          onOpenProjects: _openProjects,
        ),
      ),
    );
  }
}
