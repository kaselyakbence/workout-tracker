import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/motion.dart';
import 'package:workoutlog/domain/finish_motion.dart';

/// Phase W6: the motion constants (ANIM-10) and the finish celebrations'
/// timelines (ANIM-1, ANIM-2, storyboards 97 and 98).
void main() {
  FinishFrame at(FinishKind kind, int ms, {bool reduced = false}) =>
      FinishMotion.frame(kind, Duration(milliseconds: ms), reduced: reduced);

  group('motion constants (ANIM-10)', () {
    test('three standard durations', () {
      expect(
        [AppMotion.short, AppMotion.standard, AppMotion.long],
        const [
          Duration(milliseconds: 150),
          Duration(milliseconds: 220),
          Duration(milliseconds: 300),
        ],
      );
    });

    test('the curves are Flutter\'s ease-out and ease-in-out', () {
      for (final (mine, flutter) in [
        (MotionCurve.easeOut, Curves.easeOut),
        (MotionCurve.easeInOut, Curves.easeInOut),
      ]) {
        for (var t = 0.0; t <= 1.0; t += 0.05) {
          expect(mine.transform(t), closeTo(flutter.transform(t), 0.002));
        }
      }
      expect(AppMotion.enter, MotionCurve.easeOut);
      expect(AppMotion.loop, MotionCurve.easeInOut);
    });

    test('the curves are clamped at both ends', () {
      expect(MotionCurve.easeInOut.transform(-1), 0);
      expect(MotionCurve.easeInOut.transform(2), 1);
    });
  });

  group('finish exercise (ANIM-1)', () {
    test('one 800 ms lap of a 3 dp streak from the top-left', () {
      expect(
        FinishMotion.total(FinishKind.exercise, reduced: false),
        const Duration(milliseconds: 800),
      );
      final first = at(FinishKind.exercise, 0).streak!;
      expect(first.tail, 0);
      expect(first.width, 3);
      expect(first.glowWidth, 8);
      expect(first.length, 0.16);
      expect(first.opacity, 1);
    });

    test('it runs clockwise, ease-in-out, and closes the lap', () {
      final tails = [
        for (final ms in [0, 150, 350, 600, 799])
          at(FinishKind.exercise, ms).streak!.tail,
      ];
      for (var i = 1; i < tails.length; i++) {
        expect(tails[i], greaterThan(tails[i - 1]));
      }
      // The storyboard: past the top-right by 0.35 s, at the bottom by
      // 0.6 s, the head back at the start at the end.
      expect(tails[2], inInclusiveRange(0.2, 0.4));
      expect(tails[3], inInclusiveRange(0.5, 0.75));
      expect(tails[4] + 0.16, closeTo(1, 0.01));
    });

    test('it fades out at the end, then nothing is drawn', () {
      expect(at(FinishKind.exercise, 700).streak!.opacity, lessThan(1));
      expect(at(FinishKind.exercise, 800).streak, isNull);
      expect(at(FinishKind.exercise, 800).checkOpacity, 0);
    });

    test('reduced motion: one 200 ms outline flash, no streak', () {
      expect(
        FinishMotion.total(FinishKind.exercise, reduced: true),
        const Duration(milliseconds: 200),
      );
      expect(at(FinishKind.exercise, 0, reduced: true).outline, 0);
      expect(at(FinishKind.exercise, 100, reduced: true).outline, 1);
      expect(at(FinishKind.exercise, 100, reduced: true).streak, isNull);
      expect(at(FinishKind.exercise, 200, reduced: true).outline, 0);
    });

    test('a single haptic tick at the start', () {
      expect(FinishMotion.haptics(FinishKind.exercise), [Duration.zero]);
    });
  });

  group('finish routine (ANIM-2)', () {
    test('two laps of a 5 dp streak, then the check pops', () {
      final s = at(FinishKind.routine, 0).streak!;
      expect(s.width, 5);
      expect(s.glowWidth, 10);
      expect(s.length, 0.22);
      // Lap 1 ends by 0.55 s; lap 2 nearly done at 1.1 s.
      expect(at(FinishKind.routine, 550).streak!.tail, closeTo(0.9, 0.12));
      expect(at(FinishKind.routine, 1099).streak!.tail, closeTo(1.78, 0.01));
      expect(at(FinishKind.routine, 1100).streak, isNull);
      expect(at(FinishKind.routine, 1000).checkOpacity, 0);
    });

    test('the check pops from 1.18 to 1.0 over 300 ms', () {
      final pop = at(FinishKind.routine, 1100);
      expect(pop.checkScale, closeTo(1.18, 0.001));
      expect(at(FinishKind.routine, 1250).checkOpacity, 1);
      expect(at(FinishKind.routine, 1400).checkScale, 1);
      expect(at(FinishKind.routine, 1400).checkOpacity, 1);
    });

    test('the name appears as the check settles', () {
      expect(at(FinishKind.routine, 1200).nameOpacity, 0);
      expect(at(FinishKind.routine, 1400).nameOpacity, 1);
    });

    test('the edge glow builds during lap 2 and fades', () {
      expect(at(FinishKind.routine, 400).edgeGlow, 0);
      expect(at(FinishKind.routine, 800).edgeGlow, closeTo(0.35, 0.01));
      expect(at(FinishKind.routine, 1100).edgeGlow, closeTo(0.55, 0.01));
      expect(at(FinishKind.routine, 1400).edgeGlow, closeTo(0.18, 0.01));
      expect(at(FinishKind.routine, 1800).edgeGlow, 0);
    });

    test('check and name stay, fade out and end', () {
      final total = FinishMotion.total(FinishKind.routine, reduced: false);
      expect(total, const Duration(milliseconds: 2700));
      expect(at(FinishKind.routine, 2400).checkOpacity, 1);
      expect(at(FinishKind.routine, 2550).checkOpacity, closeTo(0.5, 0.01));
      expect(at(FinishKind.routine, 2700).checkOpacity, 0);
    });

    test('reduced motion: the check and the name fade in, no streak', () {
      final total = FinishMotion.total(FinishKind.routine, reduced: true);
      expect(total, const Duration(milliseconds: 1440));
      final mid = at(FinishKind.routine, 110, reduced: true);
      expect(mid.streak, isNull);
      expect(mid.edgeGlow, 0);
      expect(mid.checkScale, 1);
      expect(mid.checkOpacity, closeTo(0.5, 0.01));
      expect(mid.nameOpacity, mid.checkOpacity);
      expect(at(FinishKind.routine, 600, reduced: true).checkOpacity, 1);
      expect(at(FinishKind.routine, 1440, reduced: true).checkOpacity, 0);
    });

    test('a double haptic', () {
      expect(FinishMotion.haptics(FinishKind.routine), [
        Duration.zero,
        AppMotion.doubleHapticGap,
      ]);
    });
  });
}
