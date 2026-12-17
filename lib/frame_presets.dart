import 'package:flutter/material.dart';

const List<(String, double?)> kFrames = [
  ('اصلی', null),
  ('استوری/ریلز (اینستا و تلگرام) ۹:۱۶', 9 / 16),
  ('پست اینستاگرام ۴:۵', 4 / 5),
  ('پست اینستاگرام ۳:۴', 3 / 4),
  ('پست مربعی ۱:۱', 1),
  ('پست افقی اینستاگرام', 1.91),
  ('افقی تلگرام ۱۶:۹', 16 / 9),
];

/// Output frame of the video; null keeps the original shape.
final ValueNotifier<double?> videoFrame = ValueNotifier(null);

/// True keeps the whole video with black bars, false crops it.
final ValueNotifier<bool> videoPad = ValueNotifier(false);

Future<void> showFramePicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([videoFrame, videoPad]),
        builder: (context, _) => ListView(
          shrinkWrap: true,
          children: [
            SwitchListTile(
              title: const Text('کل تصویر بماند (با حاشیه‌ی سیاه)'),
              value: videoPad.value,
              onChanged: (v) => videoPad.value = v,
            ),
            for (final f in kFrames)
              ListTile(
                title: Text(f.$1),
                trailing: videoFrame.value == f.$2
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => videoFrame.value = f.$2,
              ),
          ],
        ),
      ),
    ),
  );
}
