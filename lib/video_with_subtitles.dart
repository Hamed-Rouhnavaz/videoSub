import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'frame_presets.dart';
import 'models.dart';
import 'sticker_layer.dart';
import 'sticker_store.dart';
import 'subtitle_overlay.dart';
import 'subtitle_style.dart';
import 'word_display.dart';
import 'word_mode.dart';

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
    final custom = segment?.style;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: ListenableBuilder(
          listenable: videoFrame,
          builder: (context, _) => AspectRatio(
            aspectRatio: videoFrame.value ?? controller.value.aspectRatio,
            child: ListenableBuilder(
              listenable: Listenable.merge([
                style,
                position,
                ?custom,
                videoFrame,
                videoPad,
              ]),
              builder: (context, _) {
                final eff = custom ?? style;
                final shown = displayText(
                  segment,
                  position.value,
                  eff.wordMode,
                );
                final id = segment == null ? 0 : identityHashCode(segment);
                final word = eff.wordMode == WordMode.single ? shown : '';
                return Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(
                        color: Colors.black,
                        child: FittedBox(
                          fit: videoPad.value ? BoxFit.contain : BoxFit.cover,
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox.fromSize(
                            size: controller.value.size,
                            child: VideoPlayer(controller),
                          ),
                        ),
                      ),
                    ),
                    StickerLayer(store: stickers, position: position),
                    SubtitleOverlay(
                      text: shown,
                      style: eff,
                      animKey: '$id|$word',
                      onTap: onTapSubtitle,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
