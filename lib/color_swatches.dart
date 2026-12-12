import 'package:flutter/material.dart';

const List<Color> kPalette = [
  Color(0xFFFFFFFF),
  Color(0xFF000000),
  Color(0xFFFFEB3B),
  Color(0xFFFF9800),
  Color(0xFFFF5252),
  Color(0xFFE91E63),
  Color(0xFF9C27B0),
  Color(0xFF3F51B5),
  Color(0xFF03A9F4),
  Color(0xFF00BCD4),
  Color(0xFF4CAF50),
  Color(0xFFCDDC39),
];

class ColorSwatches extends StatelessWidget {
  const ColorSwatches({
    super.key,
    required this.selected,
    required this.onPick,
  });

  final Color selected;
  final ValueChanged<Color> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in kPalette)
          GestureDetector(
            onTap: () => onPick(c),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(
                  color: c == selected ? Colors.teal : Colors.grey,
                  width: c == selected ? 3 : 1,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
