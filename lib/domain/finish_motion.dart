import '../core/motion.dart';

/// Which celebration a finish plays (FIX-44).
enum FinishKind {
  /// ANIM-1: any finished exercise.
  exercise,

  /// ANIM-2: the last exercise of a routine run.
  routine,
}

/// The streak at one moment: a dash along the content edge, measured in
/// laps from the top-left corner going clockwise (0.25 is not a corner:
/// the edge is not square). [glowLength] starts at [tail] like [length].
typedef StreakFrame = ({
  double tail,
  double length,
  double glowLength,
  double width,
  double glowWidth,
  double opacity,
});

/// Everything the finish overlay draws at one moment; zero means not
/// drawn.
final class FinishFrame {
  const FinishFrame({
    this.streak,
    this.outline = 0,
    this.edgeGlow = 0,
    this.checkOpacity = 0,
    this.checkScale = 1,
    this.nameOpacity = 0,
  });

  final StreakFrame? streak;

  /// Reduced motion on a finished exercise: the outline flash's opacity.
  final double outline;

  /// The soft glow along the edges (ANIM-2), as the colour's alpha.
  final double edgeGlow;
  final double checkOpacity;
  final double checkScale;
  final double nameOpacity;

  static const none = FinishFrame();
}

/// The finish celebrations' timelines (ANIM-1, ANIM-2; storyboards 97 and
/// 98). Pure: the overlay asks for the frame at the time elapsed.
abstract final class FinishMotion {
  /// The streak's core and glow, in dp, and their dash lengths in laps
  /// (storyboard: 3 and 8 dp, 16 % and 24 %; 5 and 10 dp, 22 % and 30 %).
  static const exerciseWidth = 3.0;
  static const exerciseGlowWidth = 8.0;
  static const exerciseDash = 0.16;
  static const exerciseGlowDash = 0.24;
  static const routineWidth = 5.0;
  static const routineGlowWidth = 10.0;
  static const routineDash = 0.22;
  static const routineGlowDash = 0.30;

  /// The glow's opacity against the core's (storyboard 0.35).
  static const glowOpacity = 0.35;

  /// The edge glow's alpha at its key moments (storyboard 98: starts as
  /// lap 1 ends, 0x59 at 0.8 s, 0x8C at 1.1 s, 0x2D at 1.4 s).
  static const _edgeGlowKeys = <(int, double)>[
    (500, 0),
    (800, 0x59 / 255),
    (1100, 0x8C / 255),
    (1400, 0x2D / 255),
    (1700, 0),
  ];

  /// How long [kind] runs in all.
  static Duration total(FinishKind kind, {required bool reduced}) =>
      switch ((kind, reduced)) {
        (FinishKind.exercise, false) => AppMotion.finishExercise,
        (FinishKind.exercise, true) => AppMotion.finishFlash,
        (FinishKind.routine, false) =>
          AppMotion.finishRoutine + AppMotion.finishHold + AppMotion.long,
        (FinishKind.routine, true) =>
          AppMotion.standard + AppMotion.finishHold + AppMotion.standard,
      };

  /// When the haptics fire: a tick at the start, or a double one (ANIM-1,
  /// ANIM-2). Reduced motion keeps them: they are not motion.
  static List<Duration> haptics(FinishKind kind) => switch (kind) {
    FinishKind.exercise => const [Duration.zero],
    FinishKind.routine => const [Duration.zero, AppMotion.doubleHapticGap],
  };

  /// The frame at [elapsed] since the finish.
  static FinishFrame frame(
    FinishKind kind,
    Duration elapsed, {
    required bool reduced,
  }) {
    final ms = elapsed.inMicroseconds / 1000;
    if (ms < 0 || elapsed >= total(kind, reduced: reduced)) {
      return FinishFrame.none;
    }
    return switch ((kind, reduced)) {
      (FinishKind.exercise, false) => FinishFrame(
        streak: _streak(
          ms,
          lapsMs: AppMotion.finishExercise.inMilliseconds,
          laps: 1,
          dash: exerciseDash,
          glowDash: exerciseGlowDash,
          width: exerciseWidth,
          glowWidth: exerciseGlowWidth,
        ),
      ),
      (FinishKind.exercise, true) => FinishFrame(
        outline: _triangle(ms / AppMotion.finishFlash.inMilliseconds),
      ),
      (FinishKind.routine, false) => _routine(ms),
      (FinishKind.routine, true) => _routineReduced(ms),
    };
  }

  static StreakFrame? _streak(
    double ms, {
    required int lapsMs,
    required int laps,
    required double dash,
    required double glowDash,
    required double width,
    required double glowWidth,
  }) {
    if (ms >= lapsMs) return null;
    final eased = AppMotion.loop.transform(ms / lapsMs);
    // It fades out over its last short duration as it closes the lap.
    final fadeFrom = lapsMs - AppMotion.short.inMilliseconds;
    final opacity = ms <= fadeFrom
        ? 1.0
        : 1 - (ms - fadeFrom) / AppMotion.short.inMilliseconds;
    return (
      tail: eased * (laps - dash),
      length: dash,
      glowLength: glowDash,
      width: width,
      glowWidth: glowWidth,
      opacity: opacity.clamp(0.0, 1.0),
    );
  }

  static FinishFrame _routine(double ms) {
    final popAt = AppMotion.finishRoutineLaps.inMilliseconds;
    final pop = AppMotion.long.inMilliseconds;
    final holdEnd =
        AppMotion.finishRoutine.inMilliseconds +
        AppMotion.finishHold.inMilliseconds;
    // The check appears at its largest and settles (ease out); the name
    // fades in over the second half of the pop; both fade out at the end.
    final shown = ms < popAt ? 0.0 : _fadeIn(ms - popAt, AppMotion.short);
    final out = ms < holdEnd ? 1.0 : 1 - (ms - holdEnd) / pop;
    final nameAt = popAt + pop - AppMotion.short.inMilliseconds;
    return FinishFrame(
      streak: _streak(
        ms,
        lapsMs: popAt,
        laps: 2,
        dash: routineDash,
        glowDash: routineGlowDash,
        width: routineWidth,
        glowWidth: routineGlowWidth,
      ),
      edgeGlow: _keyed(_edgeGlowKeys, ms),
      checkOpacity: (shown * out).clamp(0.0, 1.0),
      checkScale: ms < popAt
          ? AppMotion.checkPopScale
          : 1 +
                (AppMotion.checkPopScale - 1) *
                    (1 - AppMotion.enter.transform((ms - popAt) / pop)),
      nameOpacity: ms < nameAt
          ? 0
          : (_fadeIn(ms - nameAt, AppMotion.short) * out).clamp(0.0, 1.0),
    );
  }

  /// Reduced motion: the check and the name fade in, stay, fade out.
  static FinishFrame _routineReduced(double ms) {
    final fade = AppMotion.standard.inMilliseconds;
    final holdEnd = fade + AppMotion.finishHold.inMilliseconds;
    final opacity = ms < holdEnd
        ? _fadeIn(ms, AppMotion.standard)
        : 1 - (ms - holdEnd) / fade;
    final o = opacity.clamp(0.0, 1.0);
    return FinishFrame(checkOpacity: o, nameOpacity: o);
  }

  static double _fadeIn(double ms, Duration over) =>
      (ms / over.inMilliseconds).clamp(0.0, 1.0);

  /// Up to 1 at the middle and back to 0.
  static double _triangle(double t) =>
      (t < 0.5 ? t * 2 : (1 - t) * 2).clamp(0.0, 1.0);

  /// Linear between the keys.
  static double _keyed(List<(int, double)> keys, double ms) {
    if (ms <= keys.first.$1) return keys.first.$2;
    for (var i = 1; i < keys.length; i++) {
      final (t1, v1) = keys[i];
      if (ms <= t1) {
        final (t0, v0) = keys[i - 1];
        return v0 + (v1 - v0) * (ms - t0) / (t1 - t0);
      }
    }
    return keys.last.$2;
  }
}
