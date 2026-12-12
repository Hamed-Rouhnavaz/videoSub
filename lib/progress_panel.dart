import 'package:flutter/material.dart';

/// A thick progress bar with the percentage next to it. A null [value]
/// shows a moving bar without a percentage.
class ProgressPanel extends StatelessWidget {
  const ProgressPanel({super.key, required this.value});

  final double? value;

  @override
  Widget build(BuildContext context) {
    final v = value;
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: v, minHeight: 14),
          ),
        ),
        if (v != null) ...[
          const SizedBox(width: 8),
          Text('${(v * 100).round()}٪'),
        ],
      ],
    );
  }
}
