import 'package:flutter/material.dart';

import 'color_swatches.dart';
import 'font_catalog.dart';
import 'style_controls.dart';
import 'style_prefs.dart';
import 'style_presets.dart';
import 'subtitle_anim.dart';
import 'subtitle_style.dart';
import 'word_mode.dart';

Future<void> showStyleSheet(
  BuildContext context,
  SubtitleStyle style, {
  VoidCallback? onReset,
}) {
  final maxHeight = MediaQuery.of(context).size.height * 0.45;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    barrierColor: Colors.transparent,
    constraints: BoxConstraints(maxHeight: maxHeight),
    builder: (_) => ListenableBuilder(
      listenable: style,
      builder: (context, _) => _StyleSheet(style: style, onReset: onReset),
    ),
  );
}

class _StyleSheet extends StatelessWidget {
  const _StyleSheet({required this.style, this.onReset});

  final SubtitleStyle style;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (onReset != null)
              TextButton(
                onPressed: () {
                  onReset!();
                  Navigator.of(context).pop();
                },
                child: const Text('استفاده از استایل کلی'),
              ),
            if (onReset == null)
              OutlinedButton.icon(
                onPressed: () async {
                  await saveDefaultStyle(style);
                  if (context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.push_pin),
                label: const Text('ذخیره به‌عنوان استایل پیش‌فرض'),
              ),
            const Text('قالب آماده'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final t in kPresets)
                  ActionChip(
                    label: Text(t.name),
                    onPressed: () => applyPreset(style, t),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('فونت'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final f in kFonts)
                  ChoiceChip(
                    label: Text(
                      f.label,
                      style: TextStyle(fontFamily: f.family),
                    ),
                    selected: style.fontFamily == f.family,
                    onSelected: (_) =>
                        style.update(() => style.fontFamily = f.family),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Text('نحوه‌ی نمایش'),
            const SizedBox(height: 8),
            SegmentedButton<WordMode>(
              segments: const [
                ButtonSegment(value: WordMode.full, label: Text('کامل')),
                ButtonSegment(value: WordMode.single, label: Text('تک‌کلمه')),
                ButtonSegment(
                  value: WordMode.highlight,
                  label: Text('هایلایت'),
                ),
                ButtonSegment(value: WordMode.build, label: Text('تدریجی')),
              ],
              showSelectedIcon: false,
              selected: {style.wordMode},
              onSelectionChanged: (s) =>
                  style.update(() => style.wordMode = s.first),
            ),
            const SizedBox(height: 8),
            const Text('انیمیشن ورود'),
            const SizedBox(height: 8),
            SegmentedButton<SubtitleAnim>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: SubtitleAnim.none, label: Text('بدون')),
                ButtonSegment(value: SubtitleAnim.fade, label: Text('محو')),
                ButtonSegment(value: SubtitleAnim.pop, label: Text('پاپ')),
                ButtonSegment(value: SubtitleAnim.slide, label: Text('لغزش')),
              ],
              selected: {style.anim},
              onSelectionChanged: (s) =>
                  style.update(() => style.anim = s.first),
            ),
            LabeledSlider(
              label: 'اندازه',
              value: style.sizeFactor,
              min: 0.025,
              max: 0.09,
              onChanged: (v) => style.update(() => style.sizeFactor = v),
            ),
            LabeledSlider(
              label: 'ارتفاع',
              value: style.bottomFraction,
              min: 0.02,
              max: 0.8,
              onChanged: (v) => style.update(() => style.bottomFraction = v),
            ),
            SwitchListTile(
              dense: true,
              title: const Text('ضخیم'),
              value: style.bold,
              onChanged: (v) => style.update(() => style.bold = v),
            ),
            SwitchListTile(
              dense: true,
              title: const Text('دورخط مشکی'),
              value: style.outline,
              onChanged: (v) => style.update(() => style.outline = v),
            ),
            const Text('رنگ متن'),
            const SizedBox(height: 8),
            ColorSwatches(
              selected: style.textColor,
              onPick: (c) => style.update(() => style.textColor = c),
            ),
            const SizedBox(height: 12),
            const Text('رنگ هایلایت'),
            const SizedBox(height: 8),
            ColorSwatches(
              selected: style.highlightColor,
              onPick: (c) => style.update(() => style.highlightColor = c),
            ),
            const SizedBox(height: 12),
            const Text('رنگ پس‌زمینه'),
            const SizedBox(height: 8),
            ColorSwatches(
              selected: style.bgColor,
              onPick: (c) => style.update(() => style.bgColor = c),
            ),
            LabeledSlider(
              label: 'شفافیت',
              value: style.bgOpacity,
              min: 0,
              max: 1,
              onChanged: (v) => style.update(() => style.bgOpacity = v),
            ),
          ],
        ),
      ),
    );
  }
}
