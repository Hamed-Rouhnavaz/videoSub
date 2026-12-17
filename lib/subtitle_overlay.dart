import 'package:flutter/material.dart';

import 'subtitle_anim.dart';
import 'subtitle_style.dart';
import 'subtitle_text.dart';

class SubtitleOverlay extends StatelessWidget {
  const SubtitleOverlay({
    super.key,
    required this.text,
    required this.style,
    required this.animKey,
    required this.onTap,
  });

  final String? text;
  final SubtitleStyle style;

  /// The entry animation starts again whenever this value changes.
  final String animKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = text;
    if (t == null || t.isEmpty) return const SizedBox.shrink();
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, c) {
          final fs = c.maxWidth * style.sizeFactor;
          Widget content = SubtitleText(text: t, style: style, fontSize: fs);
          if (style.anim != SubtitleAnim.none) {
            content = TweenAnimationBuilder<double>(
              key: ValueKey(animKey),
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              builder: (context, e, child) {
                final fx = animEffect(style.anim, e);
                return Opacity(
                  opacity: fx.opacity.clamp(0.0, 1.0).toDouble(),
                  child: Transform.translate(
                    offset: Offset(0, fx.dy * fs * 2),
                    child: Transform.scale(scale: fx.scale, child: child),
                  ),
                );
              },
              child: content,
            );
          }
          return Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(
                left: 8,
                right: 8,
                bottom: c.maxHeight * style.bottomFraction,
              ),
              child: GestureDetector(
                onTap: onTap,
                onVerticalDragUpdate: (d) => style.update(() {
                  style.bottomFraction =
                      (style.bottomFraction - d.delta.dy / c.maxHeight).clamp(
                        0.02,
                        0.8,
                      );
                }),
                child: content,
              ),
            ),
          );
        },
      ),
    );
  }
}
