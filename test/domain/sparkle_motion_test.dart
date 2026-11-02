import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/motion.dart';
import 'package:workoutlog/domain/sparkle_motion.dart';

void main() {
  const n = SparkleMotion.count;

  test('seven periods, all different, from 1.4 to 2.6 s', () {
    final periods = [for (var i = 0; i < n; i++) SparkleMotion.period(i)];
    expect(periods.toSet(), hasLength(n));
    expect(periods.reduce((a, b) => a < b ? a : b), AppMotion.twinkleShortest);
    expect(periods.reduce((a, b) => a > b ? a : b), AppMotion.twinkleLongest);
    // Neighbours twinkle at clearly different speeds.
    for (var i = 1; i < n; i++) {
      expect(
        (periods[i] - periods[i - 1]).inMilliseconds.abs(),
        greaterThanOrEqualTo(200),
      );
    }
  });

  test('time 0 is the still state, so the loop starts without a jump', () {
    for (var i = 0; i < n; i++) {
      final f = SparkleMotion.frame(i, Duration.zero);
      expect(f.scale, 1);
      expect(f.opacity, 1);
      expect(f.dx, closeTo(0, 1e-9));
      expect(f.dy, closeTo(0, 1e-9));
    }
  });

  test('twinkle: down to 0.6 and 0.5 half a period in, back at a period', () {
    for (var i = 0; i < n; i++) {
      final p = SparkleMotion.period(i);
      final low = SparkleMotion.frame(i, p ~/ 2);
      expect(low.scale, closeTo(AppMotion.twinkleScale, 1e-9));
      expect(low.opacity, closeTo(AppMotion.twinkleOpacity, 1e-9));
      final back = SparkleMotion.frame(i, p);
      expect(back.scale, closeTo(1, 1e-9));
      expect(back.opacity, closeTo(1, 1e-9));
    }
  });

  test('drift stays within 6 dp and returns after two twinkles', () {
    for (var i = 0; i < n; i++) {
      final p = SparkleMotion.period(i);
      var farthest = 0.0;
      for (var ms = 0; ms <= p.inMilliseconds * 2; ms += 10) {
        final f = SparkleMotion.frame(i, Duration(milliseconds: ms));
        farthest = math.max(farthest, math.sqrt(f.dx * f.dx + f.dy * f.dy));
        expect(f.scale, inInclusiveRange(AppMotion.twinkleScale, 1));
      }
      expect(farthest, closeTo(AppMotion.driftReach, 0.01));
      final home = SparkleMotion.frame(i, p * AppMotion.driftSlowdown);
      expect(home.dx, closeTo(0, 1e-6));
      expect(home.dy, closeTo(0, 1e-6));
    }
  });

  test('the sparkles are out of step with each other', () {
    const at = Duration(milliseconds: 1200);
    final frames = [for (var i = 0; i < n; i++) SparkleMotion.frame(i, at)];
    expect({for (final f in frames) f.scale.toStringAsFixed(3)}.length, n);
  });
}
