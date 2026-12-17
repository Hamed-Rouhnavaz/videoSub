import 'package:flutter/material.dart';

import 'sticker_item.dart';
import 'sticker_store.dart';
import 'sticker_view.dart';
import 'text_sheet.dart';

/// Shows the stickers visible at the current position and lets the user
/// drag, pinch and rotate them.
class StickerLayer extends StatelessWidget {
  const StickerLayer({super.key, required this.store, required this.position});

  final StickerStore store;
  final ValueNotifier<Duration> position;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ListenableBuilder(
        listenable: Listenable.merge([store, position]),
        builder: (context, _) => LayoutBuilder(
          builder: (context, c) {
            final visible = store.items.where(
              (s) => s.visibleAt(position.value),
            );
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                for (final s in visible)
                  _sticker(context, s, c.maxWidth, c.maxHeight),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _sticker(BuildContext context, StickerItem s, double w, double h) {
    final side = s.size * w;
    final selected = store.selected == s;
    return Positioned(
      left: s.cx * w - side / 2,
      top: s.cy * h - side / 2,
      width: side,
      height: side,
      child: GestureDetector(
        onTap: () => store.select(s),
        onDoubleTap: s.isText ? () => showTextSheet(context, store, s) : null,
        onScaleStart: (_) {
          store.select(s);
          s.baseSize = s.size;
          s.baseRotation = s.rotation;
        },
        onScaleUpdate: (d) => store.update(() {
          s.cx = (s.cx + d.focalPointDelta.dx / w).clamp(0.0, 1.0).toDouble();
          s.cy = (s.cy + d.focalPointDelta.dy / h).clamp(0.0, 1.0).toDouble();
          s.size = (s.baseSize * d.scale).clamp(0.05, 1.0).toDouble();
          s.rotation = s.baseRotation + d.rotation;
        }),
        child: Transform.rotate(
          angle: s.rotation,
          child: Container(
            decoration: BoxDecoration(
              border: selected
                  ? Border.all(color: Colors.tealAccent, width: 2)
                  : null,
            ),
            child: StickerView(item: s, side: side),
          ),
        ),
      ),
    );
  }
}
