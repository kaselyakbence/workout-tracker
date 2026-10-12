import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/draft_policy.dart';
import 'package:workoutlog/domain/exercise_order.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';

ExerciseSummary summary(String name, [int? lastMillis]) => ExerciseSummary(
  exercise: Exercise(
    id: name,
    name: name,
    type: ExerciseType.repsWeight,
    categoryId: null,
    hidden: false,
    createdAtMillis: 0,
  ),
  category: null,
  lastCompleted: lastMillis == null ? null : ZonedInstant(lastMillis, 0),
  topSet: null,
);

void main() {
  group('ExerciseOrder (EX-8)', () {
    test('most recent first, never-logged last by name', () {
      final list = [
        summary('zercher'),
        summary('Old', 100),
        summary('Abs roll'),
        summary('New', 300),
        summary('mid', 200),
      ]..sort(ExerciseOrder.byLastCompleted);
      expect(
        [for (final s in list) s.exercise.name],
        ['New', 'mid', 'Old', 'Abs roll', 'zercher'],
      );
    });

    test('equal times fall back to the name, case-insensitively', () {
      final list = [summary('b', 5), summary('A', 5)]
        ..sort(ExerciseOrder.byLastCompleted);
      expect([for (final s in list) s.exercise.name], ['A', 'b']);
    });

    test('byName ignores case', () {
      final list = [summary('b'), summary('A'), summary('c')]
        ..sort(ExerciseOrder.byName);
      expect([for (final s in list) s.exercise.name], ['A', 'b', 'c']);
    });
  });

  group('settings steps (SET-3, SET-4)', () {
    test('rest timer steps 15 s within 0:15..10:00', () {
      expect(RestTimerLimits.step(105, 1), 120);
      expect(RestTimerLimits.step(105, -1), 90);
      expect(RestTimerLimits.step(15, -1), isNull);
      expect(RestTimerLimits.step(600, 1), isNull);
      expect(RestTimerLimits.step(100, 1), 120); // snaps first (100 -> 105)
    });

    test('retention steps 1 day within 1..14', () {
      expect(DraftPolicy.stepRetentionDays(3, 1), 4);
      expect(DraftPolicy.stepRetentionDays(1, -1), isNull);
      expect(DraftPolicy.stepRetentionDays(14, 1), isNull);
    });
  });
}
