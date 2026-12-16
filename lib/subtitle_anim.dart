/// How a subtitle appears on screen.
enum SubtitleAnim { none, fade, pop, slide }

/// In the exported video the animation is drawn in four steps of 45 ms.
const int kAnimStepMs = 45;
const List<double> kAnimSteps = [0.15, 0.45, 0.75, 0.95];

class AnimEffect {
  const AnimEffect(this.opacity, this.scale, this.dy);

  final double opacity;
  final double scale;

  /// Vertical offset in units of two font sizes (positive = lower).
  final double dy;
}

/// [e] goes from 0 (just appeared) to 1 (finished).
AnimEffect animEffect(SubtitleAnim a, double e) {
  switch (a) {
    case SubtitleAnim.none:
      return const AnimEffect(1, 1, 0);
    case SubtitleAnim.fade:
      return AnimEffect(e, 1, 0);
    case SubtitleAnim.pop:
      return AnimEffect(e, 0.7 + 0.3 * e, 0);
    case SubtitleAnim.slide:
      return AnimEffect(e, 1, (1 - e) * 0.8);
  }
}
