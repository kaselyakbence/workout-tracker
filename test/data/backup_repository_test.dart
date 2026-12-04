import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';

import '../domain/backup_test.dart' show encode, fixture;
import '../helpers/test_db.dart';

double lb(double v) => UnitConverter.displayToKg(v, WeightUnit.lb);

/// A varied database: categories (one hidden), exercises (reps-only,
/// hidden, hidden category), finished entries in three offsets, a draft,
/// and body measurements with extras.
Future<void> seedVaried(TestRepos r) async {
  final chest = await r.categories.create('Chest');
  final forearm = await r.categories.create('Forearm');
  final bench = await r.exercises.create(
    name: 'Bench Press',
    categoryId: chest.id,
  );
  final pull = await r.exercises.create(
    name: 'Pull-up',
    type: ExerciseType.repsOnly,
  );
  final curl = await r.exercises.create(
    name: 'Wrist Curl',
    categoryId: forearm.id,
  );
  await r.categories.setHidden(forearm.id, hidden: true);
  await r.exercises.setHidden(curl.id, hidden: true);

  Future<void> finished(
    Exercise x,
    ZonedInstant at,
    List<SetData> sets, {
    String? notes,
  }) async {
    late EntryDetail d;
    for (final s in sets) {
      d = await r.entries.addDraftSet(
        exerciseId: x.id,
        set: s,
        performedAt: at,
        notes: notes,
      );
    }
    await r.entries.finishDraft(d.entry.id);
  }

  await finished(bench, at(2025, 11, 21, 10, 56, 60), [
    SetData(reps: 8, weightKg: lb(88)),
    SetData(reps: 6, weightKg: lb(88.5)),
  ], notes: 'Felt strong');
  await finished(pull, at(2026, 7, 4, 12, 30, -300), const [
    SetData(reps: 12),
    SetData(reps: 9),
  ]);
  await finished(curl, at(2026, 3, 1, 16, 45, 330), const [
    SetData(reps: 15, weightKg: 0),
  ]);
  // A draft: never exported (IO-2).
  await r.entries.addDraftSet(
    exerciseId: bench.id,
    set: const SetData(reps: 3, weightKg: 50),
    performedAt: at(2026, 10, 12, 15),
  );
  await r.body.add(
    BodyMeasurementInput(
      measuredAt: at(2026, 3, 25, 15, 45, 60),
      weightKg: lb(63.5),
      bodyFatPercent: 11,
      values: const [
        MeasurementValue(kind: MeasurementKind.waistCm, value: 80.01),
        MeasurementValue(
          kind: MeasurementKind.custom,
          value: 35.5,
          name: 'Arm',
          unit: 'cm',
        ),
      ],
    ),
  );
  await r.body.add(
    BodyMeasurementInput(
      measuredAt: at(2026, 2, 24, 18, 6, 60),
      weightKg: lb(65.5),
      notes: 'Morning',
    ),
  );
}

Future<String> exportText(TestRepos r) async => encode(
  await r.backup.exportData(
    settings: const AppSettings(),
    exportedAt: const ZonedInstant(0, 0),
  ),
);

Future<ImportPlan> planFor(TestRepos r, String text) async =>
    ImportPlanner.plan(BackupCodec.decode(text), await r.backup.existing());

Future<Map<String, int>> counts(AppDatabase db) async {
  Future<int> n(String table) async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM $table').getSingle())
          .read<int>('n');
  return {
    for (final t in [
      'categories',
      'exercises',
      'entries',
      'sets',
      'body_measurements',
      'body_measurement_values',
      // schema v2 (`cardio_intervals` was dropped in v3)
      'routines',
      'routine_items',
      // schema v3
      'cardio_fields',
      'cardio_values',
      'routine_completions',
      // schema v6
      'cardio_session_intervals',
      'cardio_interval_values',
    ])
      t: await n(t),
  };
}

void main() {
  test(
    'export → import into an empty database reproduces everything',
    () async {
      final source = TestRepos();
      await seedVaried(source);
      final text = await exportText(source);

      final target = TestRepos();
      final plan = await planFor(target, text);
      await target.backup.apply(plan);
      expect(await exportText(target), text);

      // Drafts stay home; hidden items and offsets travel.
      final json = jsonDecode(text) as Map<String, Object?>;
      expect(json['entries'] as List, hasLength(3));
      final hidden = await target.exercises.watchHidden().first;
      expect(hidden.single.name, 'Wrist Curl');
      final cats = await target.categories.watchHidden().first;
      expect(cats.single.name, 'Forearm');
      final pull = await target.entries
          .watchFinishedInRange(LocalDate(2026, 7, 4), LocalDate(2026, 7, 4))
          .first;
      expect(pull.single.entry.performedAt.offsetMinutes, -300);
      expect(pull.single.sets.map((s) => s.data.weightKg), [null, null]);
      expect(await target.entries.watchDrafts().first, isEmpty);
    },
  );

  test('lb-entered weights survive exactly in kg (UNIT-1, UNIT-7)', () async {
    final source = TestRepos();
    await seedVaried(source);
    final target = TestRepos();
    await target.backup.apply(await planFor(target, await exportText(source)));
    final bench = await target.entries
        .watchFinishedInRange(LocalDate(2025, 11, 21), LocalDate(2025, 11, 21))
        .first;
    final w = bench.single.sets.first.data.weightKg!;
    expect(roundHalfUp(UnitConverter.kgToDisplay(w, WeightUnit.lb)), 88);
    expect(bench.single.entry.notes, 'Felt strong');
  });

  test('importing the same file twice changes nothing (IO-4)', () async {
    final r = TestRepos();
    final text = fixture();
    await r.backup.apply(await planFor(r, text));
    final before = await counts(r.db);
    final second = await planFor(r, text);
    expect(second.isEmpty, isTrue);
    expect(second.skippedItems, 10);
    await r.backup.apply(second);
    expect(await counts(r.db), before);
  });

  test('merges by name into existing items (IO-6, D23)', () async {
    final r = TestRepos();
    final chest = await r.categories.create('chest');
    final bench = await r.exercises.create(
      name: 'bench press',
      categoryId: chest.id,
    );
    await r.backup.apply(await planFor(r, fixture()));
    final names = (await r.exercises.watchSummaries().first)
        .map((s) => s.exercise.name)
        .toList();
    expect(names.where((n) => n.toLowerCase() == 'bench press'), hasLength(1));
    final history = await r.entries.watchFinishedForExercise(bench.id).first;
    expect(history, hasLength(1), reason: 'the imported session attached');
    expect((await counts(r.db))['categories'], 2, reason: 'chest + Forearm');
  });

  test('a type clash imports a suffixed exercise (D31)', () async {
    final r = TestRepos();
    await r.exercises.create(name: 'Pull-up');
    final plan = await planFor(r, fixture());
    expect(plan.renamed, [(from: 'Pull-up', to: 'Pull-up (2)')]);
    await r.backup.apply(plan);
    final all = await r.exercises.watchSummaries().first;
    final suffixed = all.firstWhere((s) => s.exercise.name == 'Pull-up (2)');
    expect(suffixed.exercise.type, ExerciseType.repsOnly);
    expect(
      await r.entries.watchFinishedForExercise(suffixed.exercise.id).first,
      hasLength(1),
    );
  });

  test('a failed apply leaves the database unchanged (IO-5)', () async {
    final r = TestRepos();
    await seedVaried(r);
    final before = await counts(r.db);
    final good = await planFor(r, fixture());
    // Forge an entry that points at an exercise that doesn't exist.
    final broken = ImportPlan(
      categories: good.categories,
      exercises: good.exercises,
      entries: [
        ...good.entries,
        good.entries.first.withExercise('ffffffff-0000-4000-8000-000000000000'),
      ],
      measurements: good.measurements,
      categoryCount: good.categoryCount,
      exerciseCount: good.exerciseCount,
      entryCount: good.entryCount,
      setCount: good.setCount,
      measurementCount: good.measurementCount,
      renamed: good.renamed,
    );
    await expectLater(r.backup.apply(broken), throwsA(anything));
    expect(await counts(r.db), before);
  });

  test('extra measurements and notes round-trip (BODY-3)', () async {
    final r = TestRepos();
    await r.backup.apply(await planFor(r, fixture()));
    final all = await r.body.watchAll().first;
    final withValues = all.firstWhere((m) => m.values.isNotEmpty);
    expect(withValues.values.map((v) => (v.kind, v.name, v.unit, v.value)), [
      (MeasurementKind.waistCm, null, null, 80.01),
      (MeasurementKind.custom, 'Arm', 'cm', 35.5),
    ]);
    expect(all.firstWhere((m) => m.values.isEmpty).notes, 'Morning');
  });

  test('imported entries store createdAt = finishedAt (D24)', () async {
    final r = TestRepos();
    await r.backup.apply(await planFor(r, fixture()));
    final row =
        await (r.db.select(r.db.entries)..where(
              (e) => e.id.equals('6f1c0b6e-0a4e-4a0e-9d57-3f1f4b6a0201'),
            ))
            .getSingle();
    expect(row.createdAt, row.finishedAt);
    expect(row.status, EntryStatus.finished);
  });
}
