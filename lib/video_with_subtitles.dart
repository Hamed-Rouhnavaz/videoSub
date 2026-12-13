import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'models.dart';
import 'sticker_layer.dart';
import 'sticker_store.dart';
import 'subtitle_overlay.dart';
import 'subtitle_style.dart';
import 'word_display.dart';

class VideoWithSubtitles extends StatelessWidget {
  const VideoWithSubtitles({
    super.key,
    required this.controller,
    required this.style,
    required this.stickers,
    required this.position,
    required this.segment,
    required this.onTapSubtitle,
  });

  final VideoPlayerController controller;
  final SubtitleStyle style;
  final StickerStore stickers;
  final ValueNotifier<Duration> position;
  final SubtitleSegment? segment;
  final VoidCallback onTapSubtitle;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.45;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: AspectRatio(
          aspectRatio: controller.value.aspectRatio,
          child: ListenableBuilder(
            listenable: Listenable.merge([style, position]),
            builder: (context, _) => Stack(
              children: [
                VideoPlayer(controller),
                StickerLayer(store: stickers, position: position),
                SubtitleOverlay(
                  text: displayText(segment, position.value, style.wordMode),
                  style: style,
                  onTap: onTapSubtitle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
