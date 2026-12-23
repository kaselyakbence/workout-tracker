import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/mappers.dart';
import 'package:workoutlog/data/repositories/drift_backup_repository.dart';
import 'package:workoutlog/data/repositories/drift_body_measurement_repository.dart';
import 'package:workoutlog/data/repositories/drift_cardio_field_repository.dart';
import 'package:workoutlog/data/repositories/drift_category_repository.dart';
import 'package:workoutlog/data/repositories/drift_entry_repository.dart';
import 'package:workoutlog/data/repositories/drift_exercise_repository.dart';
import 'package:workoutlog/data/repositories/drift_install_state_repository.dart';
import 'package:workoutlog/data/repositories/drift_preset_repository.dart';
import 'package:workoutlog/data/repositories/drift_routine_completion_repository.dart';
import 'package:workoutlog/data/repositories/drift_routine_repository.dart';
import 'package:workoutlog/data/repositories/drift_run_repository.dart';
import 'package:workoutlog/data/repositories/drift_settings_repository.dart';
import 'package:workoutlog/data/repositories/drift_statistics_repository.dart';
import 'package:workoutlog/domain/hints.dart';
import 'package:workoutlog/domain/models/models.dart';

import 'fake_clock.dart';

/// A fresh in-memory database, closed after the test.
AppDatabase openTestDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}

/// All repositories over one in-memory database and a shared fake clock.
class TestRepos {
  TestRepos({DateTime? now})
    : this.over(openTestDb(), FakeClock(now ?? DateTime.utc(2026, 10, 12, 17)));

  /// Repositories over an existing database (e.g. one shared with a
  /// widget test's app).
  TestRepos.over(this.db, this.clock) {
    categories = DriftCategoryRepository(db, clock);
    exercises = DriftExerciseRepository(db, clock);
    entries = DriftEntryRepository(db, clock);
    body = DriftBodyMeasurementRepository(db);
    settings = DriftSettingsRepository(db);
    backup = DriftBackupRepository(db);
    routines = DriftRoutineRepository(db, clock);
    runs = DriftRunRepository(db);
    cardioFields = DriftCardioFieldRepository(db);
    completions = DriftRoutineCompletionRepository(db);
    statistics = DriftStatisticsRepository(db);
    presets = DriftPresetRepository(db, categories, exercises, routines);
    install = DriftInstallStateRepository(db);
  }

  final AppDatabase db;
  final FakeClock clock;
  late final DriftCategoryRepository categories;
  late final DriftExerciseRepository exercises;
  late final DriftEntryRepository entries;
  late final DriftBodyMeasurementRepository body;
  late final DriftSettingsRepository settings;
  late final DriftBackupRepository backup;
  late final DriftRoutineRepository routines;
  late final DriftRunRepository runs;
  late final DriftCardioFieldRepository cardioFields;
  late final DriftRoutineCompletionRepository completions;
  late final DriftStatisticsRepository statistics;
  late final DriftPresetRepository presets;
  late final DriftInstallStateRepository install;

  /// The completions finished on local dates `[from, to]`, newest first,
  /// for checks of what was stored (the app reads them by session).
  Future<List<RoutineCompletion>> completionsBetween(
    LocalDate from,
    LocalDate to,
  ) async => [
    for (final c in await _allCompletions())
      if (c.finishedAt.localDate.compareTo(from) >= 0 &&
          c.finishedAt.localDate.compareTo(to) <= 0)
        c,
  ];

  /// The newest completion whose run was going on at [millis].
  Future<RoutineCompletion?> completionAt(int millis) async =>
      (await _allCompletions())
          .where(
            (c) =>
                c.startedAtMillis <= millis && millis <= c.finishedAt.utcMillis,
          )
          .firstOrNull;

  Future<List<RoutineCompletion>> _allCompletions() async => [
    for (final row in await db.select(db.routineCompletions).get())
      row.toModel(),
  ]..sort((a, b) => b.finishedAt.utcMillis.compareTo(a.finishedAt.utcMillis));

  /// Marks H1 to H5 seen, for layout tests that measure a screen without
  /// its one-time hint (U9).
  Future<void> seeAllHints() async {
    for (final h in Hint.values) {
      await install.markHintSeen(h);
    }
  }
}

/// An instant at the given UTC wall time with an offset (default UTC).
ZonedInstant at(
  int y,
  int m,
  int d, [
  int h = 0,
  int min = 0,
  int offset = 0,
]) =>
    ZonedInstant(DateTime.utc(y, m, d, h, min).millisecondsSinceEpoch, offset);
