import 'dart:math' as math;

import '../core/motion.dart';

/// One sparkle at one moment: its scale and opacity (the twinkle) and how
/// far it has drifted from where it rests, in dp.
typedef SparkleFrame = ({double scale, double opacity, double dx, double dy});

/// The perfect streak's loop (ANIM-4, FIX-42, storyboard 99): each of the
/// seven sparkles twinkles on its own period and drifts round a small loop
/// that starts and ends where it rests. At time 0 every sparkle is at rest
/// and full size, the still state (screen 83 and reduced motion), so the
/// loop starts from the opening's end without a jump.
abstract final class SparkleMotion {
  /// The sparkles in the sheet (five round the flame, two round the dots).
  static const count = 7;

  /// Twinkle periods, spread evenly over 1.4 to 2.6 s and shuffled so
  /// neighbours differ (sparkle `i` takes step `_order[i]` of six).
  static const _order = [0, 4, 2, 6, 1, 5, 3];

  /// The direction each sparkle drifts out to, in turns from the right.
  static const _heading = [0.62, 0.15, 0.88, 0.40, 0.70, 0.30, 0.05];

  static const still = (scale: 1.0, opacity: 1.0, dx: 0.0, dy: 0.0);

  /// Sparkle [i]'s twinkle period.
  static Duration period(int i) {
    final shortest = AppMotion.twinkleShortest.inMilliseconds;
    final spread = AppMotion.twinkleLongest.inMilliseconds - shortest;
    return Duration(milliseconds: shortest + spread * _order[i] ~/ 6);
  }

  /// Sparkle [i] at [elapsed] since the loop started.
  static SparkleFrame frame(int i, Duration elapsed) {
    final ms = elapsed.inMicroseconds / 1000;
    final p = period(i).inMilliseconds;
    // 1 at rest, 0 at the bottom of the twinkle; cosine eases both ends.
    final twinkle = 0.5 + 0.5 * math.cos(2 * math.pi * ms / p);
    final scale =
        AppMotion.twinkleScale + (1 - AppMotion.twinkleScale) * twinkle;
    final opacity =
        AppMotion.twinkleOpacity + (1 - AppMotion.twinkleOpacity) * twinkle;
    // A circle through the rest point, so the farthest point is its
    // diameter, driftReach, away.
    final angle = 2 * math.pi * ms / (p * AppMotion.driftSlowdown);
    const radius = AppMotion.driftReach / 2;
    final heading = 2 * math.pi * _heading[i];
    final out = radius * (1 - math.cos(angle));
    final side = radius * math.sin(angle);
    return (
      scale: scale,
      opacity: opacity,
      dx: out * math.cos(heading) - side * math.sin(heading),
      dy: out * math.sin(heading) + side * math.cos(heading),
    );
  }
}
