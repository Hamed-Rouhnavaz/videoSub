import 'package:flutter/material.dart';

import 'sticker_item.dart';
import 'sticker_store.dart';
import 'time_stepper.dart';

/// Timing and delete controls for the selected sticker.
class StickerEditor extends StatelessWidget {
  const StickerEditor({
    super.key,
    required this.store,
    required this.item,
    required this.total,
  });

  final StickerStore store;
  final StickerItem item;
  final Duration total;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            TimeStepper(
              label: 'شروع',
              value: item.start,
              onChanged: (d) => store.update(() => item.start = d),
            ),
            TimeStepper(
              label: 'پایان',
              value: item.end,
              onChanged: (d) => store.update(() => item.end = d),
            ),
            Row(
              children: [
                TextButton(
                  onPressed: () => store.update(() {
                    item.start = Duration.zero;
                    item.end = total;
                  }),
                  child: const Text('کل ویدیو'),
                ),
                TextButton(
                  onPressed: () => store.update(() => item.rotation = 0),
                  child: const Text('صاف کردن'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => store.remove(item),
                  icon: const Icon(Icons.delete),
                  label: const Text('حذف'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
