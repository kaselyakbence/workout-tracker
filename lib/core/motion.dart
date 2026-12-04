/// Animation durations and curves (ANIM-10, DESIGN_TOKENS "Motion"). Every
/// timing is defined here once. Pure Dart: `lib/app/motion.dart` turns the
/// curves into Flutter curves and holds the one reduced-motion check.
abstract final class AppMotion {
  /// The three standard durations.
  static const short = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 220);
  static const long = Duration(milliseconds: 300);

  /// Things entering ease out; loops and the streak ease in and out.
  static const enter = MotionCurve.easeOut;
  static const loop = MotionCurve.easeInOut;

  /// A theme or mode change cross-fades the colours (ANIM-5, THEME-6).
  static const themeChange = standard;

  // ANIM-1, finish exercise (storyboard 97).
  /// One lap of the streak.
  static const finishExercise = Duration(milliseconds: 800);

  /// Reduced motion: one outline flash instead.
  static const finishFlash = Duration(milliseconds: 200);

  // ANIM-2, finish routine (storyboard 98, A81 proposed numbers).
  /// The whole celebration before the check is held: two laps, then the
  /// check pops (storyboard frames: laps end at 1.1 s, settled at 1.4 s).
  static const finishRoutine = Duration(milliseconds: 1400);

  /// The two laps.
  static const finishRoutineLaps = Duration(milliseconds: 1100);

  /// The check pops from [checkPopScale] to 1 over [long].
  static const checkPopScale = 1.18;

  /// How long the check and the name stay before they fade out (PROPOSED:
  /// the storyboard ends with them on screen).
  static const finishHold = Duration(milliseconds: 1000);

  /// The second tap of the routine's double haptic.
  static const doubleHapticGap = Duration(milliseconds: 120);

  // ANIM-3, perfect streak opening (wireframe 83).
  /// The dots fill left to right, [dotStep] apart, each over [dotFade].
  static const dotStep = Duration(milliseconds: 40);
  static const dotFade = Duration(milliseconds: 120);

  /// Then the ring pulses once, up to [pulseScale] and back, over [long].
  static const pulse = long;
  static const pulseScale = 1.06;

  // ANIM-4, the perfect streak's loop (storyboard 99, A81 proposed numbers).
  /// Each sparkle twinkles on its own period, from [twinkleShortest] to
  /// [twinkleLongest].
  static const twinkleShortest = Duration(milliseconds: 1400);
  static const twinkleLongest = Duration(milliseconds: 2600);

  /// At the bottom of a twinkle a sparkle is this small and this faint
  /// (storyboard 99: scale 0.6, opacity 0.5).
  static const twinkleScale = 0.6;
  static const twinkleOpacity = 0.5;

  /// Each drifts round a small loop that takes it up to [driftReach] dp
  /// from where it rests, [driftSlowdown] times slower than its twinkle.
  static const driftReach = 6.0;
  static const driftSlowdown = 2;

  // ANIM-6, a new set.
  /// The row slides in from the right over [standard]; its numbers tick
  /// in over [short], ending with the slide.
  static const newSet = standard;
  static const numberTick = short;

  // ANIM-7, switches, segments and buttons.
  /// The knob and the highlight slide over [short].
  static const toggle = short;

  /// Buttons press in to [pressScale] over [press].
  static const press = Duration(milliseconds: 100);
  static const pressScale = 0.97;

  /// ANIM-8: the page title cross-fades.
  static const titleFade = standard;

  /// ANIM-9: a deleted row collapses.
  static const rowCollapse = standard;

  // ANIM-11, the new-record sheet.
  /// The sheet slides up over [recordSheet]; with reduced motion it fades
  /// in over the same time.
  static const recordSheet = long;

  /// The trophy pops from [recordPopScale] to 1 over [recordPop].
  static const recordPop = long;
  static const recordPopScale = 1.15;

  // PR-9, the History jump: the record's set is lit in `tint` and fades
  // out over the last [recordFlashFade] of [recordFlash] ("for a
  // moment"). A colour fade, so reduced motion keeps it.
  static const recordFlash = Duration(milliseconds: 1800);
  static const recordFlashFade = Duration(milliseconds: 600);

  // TIME-6 (sprint 8): the stopwatch's ring glides to each new second
  // over [holdRing], evenly ([MotionCurve.linear]); reduced motion steps.
  static const holdRing = Duration(seconds: 1);

  /// [duration], or none when the phone asks for reduced motion (the
  /// system "remove animations" setting, ANIM-10).
  static Duration orNone(Duration duration, {required bool reduced}) =>
      reduced ? Duration.zero : duration;
}

/// A cubic Bézier easing curve from (0, 0) to (1, 1), the same maths as
/// Flutter's `Cubic`, so the domain can ease without Flutter.
final class MotionCurve {
  const MotionCurve(this.a, this.b, this.c, this.d);

  /// The control points (a, b) and (c, d).
  final double a;
  final double b;
  final double c;
  final double d;

  /// Even speed (the stopwatch ring).
  static const linear = MotionCurve(0, 0, 1, 1);

  /// Flutter's `Curves.easeOut` and `Curves.easeInOut`.
  static const easeOut = MotionCurve(0, 0, 0.58, 1);
  static const easeInOut = MotionCurve(0.42, 0, 0.58, 1);

  static double _evaluate(double p1, double p2, double m) =>
      3 * p1 * (1 - m) * (1 - m) * m + 3 * p2 * (1 - m) * m * m + m * m * m;

  /// The eased value at [t] (clamped to 0..1).
  double transform(double t) {
    if (t <= 0) return 0;
    if (t >= 1) return 1;
    var start = 0.0;
    var end = 1.0;
    while (true) {
      final mid = (start + end) / 2;
      final estimate = _evaluate(a, c, mid);
      if ((t - estimate).abs() < 0.001) return _evaluate(b, d, mid);
      if (estimate < t) {
        start = mid;
      } else {
        end = mid;
      }
    }
  }
}
