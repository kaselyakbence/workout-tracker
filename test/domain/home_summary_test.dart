import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/formatters.dart';
import 'package:workoutlog/core/relative_time.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/draft_policy.dart';
import 'package:workoutlog/domain/home_summary.dart';
import 'package:workoutlog/domain/models/models.dart';

double lb(double v) => UnitConverter.displayToKg(v, WeightUnit.lb);

const _day = 24 * 3600 * 1000;

EntryDetail entry(
  String name,
  DateTime wall,
  List<(int, double?)> sets, {
  EntryStatus status = EntryStatus.finished,
  int createdAtMillis = 0,
  ExerciseType type = ExerciseType.repsWeight,
  WeightUnit? unit,
  int finishedAtMillis = 0,
}) => EntryDetail(
  entry: Entry(
    id: '$name-${wall.millisecondsSinceEpoch}',
    exerciseId: name,
    status: status,
    performedAt: const FixedOffsetZone(120).fromWallClock(wall),
    notes: null,
    createdAtMillis: createdAtMillis,
    finishedAtMillis: status == EntryStatus.finished ? finishedAtMillis : null,
  ),
  exercise: Exercise(
    id: name,
    name: name,
    type: type,
    categoryId: null,
    hidden: false,
    createdAtMillis: 0,
    weightUnit: unit,
  ),
  sets: [
    for (var i = 0; i < sets.length; i++)
      WorkoutSet(
        id: '$name$i',
        entryId: name,
        position: i + 1,
        data: SetData(reps: sets[i].$1, weightKg: sets[i].$2),
      ),
  ],
);

/// The base sample profile's workout on Mon 12 Oct 2026 (WIREFRAME_SAMPLE_
/// DATA): hand-computed totals 3 exercises, 15 sets, 140 reps, 9,304 lb.
final sampleWorkout = [
  entry('Landmine 180', DateTime(2026, 10, 12, 10, 22), [
    (6, lb(0)),
    (6, lb(0)),
    (8, lb(0)),
    (8, lb(0)),
    (8, lb(11)),
  ]),
  entry('Ab Machine', DateTime(2026, 10, 12, 9, 56), [
    for (final w in [115.0, 115.0, 115.0, 125.0, 125.0, 125.0]) (12, lb(w)),
  ]),
  entry('Kettlebell Halo', DateTime(2026, 10, 12, 10, 12), [
    for (var i = 0; i < 4; i++) (8, lb(18)),
  ]),
];

void main() {
  final today = LocalDate(2026, 10, 12);

  group('HomeSummary (HOME-1..4)', () {
    test('hand-computed totals match the sample workout', () {
      final s = HomeSummary.from(sampleWorkout, today)!;
      expect(s.totals.exercises, 3);
      expect(s.totals.sets, 15);
      expect(s.totals.reps, 140);
      expect(
        NumberFormatter('en_GB').total(s.totals.volumeKg, WeightUnit.lb),
        '9,304',
      );
      expect(s.date, today);
      expect(formatRelativeAge(s.age, capitalize: true), 'Today');
    });

    test('details are newest first', () {
      final s = HomeSummary.from(sampleWorkout, today)!;
      expect(s.entries.map((e) => e.exercise.name), [
        'Landmine 180',
        'Kettlebell Halo',
        'Ab Machine',
      ]);
    });

    test('drafts never count (HOME-9, DRAFT-3)', () {
      final withDraft = [
        ...sampleWorkout,
        entry('Bench Press', DateTime(2026, 10, 12, 10, 30), [
          (8, lb(88)),
        ], status: EntryStatus.draft),
      ];
      final s = HomeSummary.from(withDraft, today)!;
      expect(s.totals.exercises, 3);
      expect(s.totals.sets, 15);
    });

    test('a cardio session counts as an exercise, never toward sets, reps '
        'or volume (CARDIO-11)', () {
      final s = HomeSummary.from([
        entry('Bench Press', DateTime(2026, 10, 12, 10), [(8, 40), (6, 50)]),
        entry(
          'Stairmaster',
          DateTime(2026, 10, 12, 10, 30),
          const [],
          type: ExerciseType.cardio,
        ),
      ], today)!;
      expect(s.totals.exercises, 2);
      expect(s.totals.sets, 2);
      expect(s.totals.reps, 14);
      expect(s.totals.volumeKg, 8 * 40 + 6 * 50);
      expect(s.entries.map((e) => e.exercise.name), [
        'Stairmaster',
        'Bench Press',
      ]);
    });

    test('no finished entries: no summary (first-run variant, HOME-7)', () {
      expect(HomeSummary.from(const [], today), isNull);
    });

    test("the routine anchor is the latest finish time (HOME-2', A44)", () {
      final s = HomeSummary.from([
        entry('A', DateTime(2026, 10, 12, 10), [(5, 20)], finishedAtMillis: 7),
        // Logged earlier but finished last (a resumed draft): it decides.
        entry('B', DateTime(2026, 10, 12, 9), [(5, 20)], finishedAtMillis: 9),
        entry('C', DateTime(2026, 10, 12, 11), [
          (5, 20),
        ], status: EntryStatus.draft),
      ], today)!;
      expect(s.latestFinishedAtMillis, 9);
    });

    test('day label follows the newest entry: "Yesterday", "3 days ago"', () {
      HomeSummary at(int day) => HomeSummary.from([
        entry('X', DateTime(2026, 10, day, 18), [(5, 20)]),
      ], today)!;
      expect(formatRelativeAge(at(11).age, capitalize: true), 'Yesterday');
      expect(formatRelativeAge(at(9).age, capitalize: true), '3 days ago');
    });
  });

  group('DraftBanner (DRAFT-5, DRAFT-7)', () {
    final now = DateTime(2026, 10, 12, 17).millisecondsSinceEpoch;
    EntryDetail draft(String name, int createdAt, {int sets = 3}) => entry(
      name,
      DateTime(2026, 10, 11, 17),
      [for (var i = 0; i < sets; i++) (8, lb(88))],
      status: EntryStatus.draft,
      createdAtMillis: createdAt,
    );

    test('none without drafts', () {
      expect(
        DraftBanner.from(const [], nowMillis: now, retentionDays: 3),
        isNull,
      );
    });

    test('sample: created yesterday 17:00, 3-day retention → 2 days', () {
      final b = DraftBanner.from(
        [draft('Bench Press', now - _day)],
        nowMillis: now,
        retentionDays: 3,
      )!;
      expect(b.draft.exercise.name, 'Bench Press');
      expect(b.others, 0);
      expect(b.expiresIn, const DraftExpiry(2));
      expect(b.expiresAtMillis, now + 2 * _day);
    });

    test('shows the soonest-expiring draft and counts the others', () {
      final b = DraftBanner.from(
        [
          draft('Squat', now - _day ~/ 2),
          draft('Row', now - 2 * _day - 3600 * 1000),
          draft('Curl', now - _day),
        ],
        nowMillis: now,
        retentionDays: 3,
      )!;
      expect(b.draft.exercise.name, 'Row');
      expect(b.others, 2);
      // 23 hours left → "today".
      expect(b.expiresIn, const DraftExpiry(0));
    });

    test('expired but not yet purged drafts are left out', () {
      final b = DraftBanner.from(
        [draft('Old', now - 3 * _day), draft('New', now - 1000)],
        nowMillis: now,
        retentionDays: 3,
      )!;
      expect(b.draft.exercise.name, 'New');
      expect(b.others, 0);
      expect(
        DraftBanner.from(
          [draft('Old', now - 3 * _day)],
          nowMillis: now,
          retentionDays: 3,
        ),
        isNull,
      );
    });
  });
}
