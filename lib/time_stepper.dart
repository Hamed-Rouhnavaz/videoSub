import 'package:flutter/material.dart';

class TimeStepper extends StatelessWidget {
  const TimeStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final Duration value;
  final ValueChanged<Duration> onChanged;

  void _shift(int ms) {
    final next = value + Duration(milliseconds: ms);
    onChanged(next.isNegative ? Duration.zero : next);
  }

  @override
  Widget build(BuildContext context) {
    final secs = (value.inMilliseconds / 1000).toStringAsFixed(1);
    return Row(
      children: [
        SizedBox(width: 56, child: Text(label)),
        IconButton(
          onPressed: () => _shift(-100),
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Text('$secs ث'),
        IconButton(
          onPressed: () => _shift(100),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}
