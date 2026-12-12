import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'subtitle_overlay.dart';

class VideoWithSubtitles extends StatelessWidget {
  const VideoWithSubtitles({
    super.key,
    required this.controller,
    required this.text,
    required this.onTapSubtitle,
  });

  final VideoPlayerController controller;
  final String? text;
  final VoidCallback onTapSubtitle;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.45;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: AspectRatio(
          aspectRatio: controller.value.aspectRatio,
          child: Stack(
            children: [
              VideoPlayer(controller),
              SubtitleOverlay(text: text, onTap: onTapSubtitle),
            ],
          ),
        ),
      ),
    );
  }
}
