import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../domain/hints.dart';
import '../domain/models/models.dart';
import '../domain/repositories.dart';
import '../domain/settings/app_settings.dart';
import '../domain/streaks.dart';
import 'database/app_database.dart';
import 'repositories/drift_backup_repository.dart';
import 'repositories/drift_body_measurement_repository.dart';
import 'repositories/drift_cardio_field_repository.dart';
import 'repositories/drift_category_repository.dart';
import 'repositories/drift_entry_repository.dart';
import 'repositories/drift_exercise_repository.dart';
import 'repositories/drift_install_state_repository.dart';
import 'repositories/drift_preset_repository.dart';
import 'repositories/drift_routine_completion_repository.dart';
import 'repositories/drift_routine_repository.dart';
import 'repositories/drift_run_repository.dart';
import 'repositories/drift_settings_repository.dart';
import 'repositories/drift_statistics_repository.dart';

// Riverpod wiring for the data layer. Widgets read these providers; they
// never touch drift directly. Tests override [appDatabaseProvider] with an
// in-memory database. (React analogy: context providers for API clients.)

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => DriftCategoryRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(clockProvider),
  ),
);

final exerciseRepositoryProvider = Provider<ExerciseRepository>(
  (ref) => DriftExerciseRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(clockProvider),
  ),
);

final entryRepositoryProvider = Provider<EntryRepository>(
  (ref) => DriftEntryRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(clockProvider),
  ),
);

/// A cardio activity's fields (sprint 3, CARDIO-3).
final cardioFieldRepositoryProvider = Provider<CardioFieldRepository>(
  (ref) => DriftCardioFieldRepository(ref.watch(appDatabaseProvider)),
);

/// Routine completions (sprint 3, ROUT-16).
final routineCompletionRepositoryProvider =
    Provider<RoutineCompletionRepository>(
      (ref) => DriftRoutineCompletionRepository(ref.watch(appDatabaseProvider)),
    );

/// Routines (sprint 2, ROUT-1 to ROUT-3).
final routineRepositoryProvider = Provider<RoutineRepository>(
  (ref) => DriftRoutineRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(clockProvider),
  ),
);

/// The add-only preset loader (sprint 4, PRE-1 to PRE-13).
final presetRepositoryProvider = Provider<PresetRepository>(
  (ref) => DriftPresetRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(categoryRepositoryProvider),
    ref.watch(exerciseRepositoryProvider),
    ref.watch(routineRepositoryProvider),
  ),
);

/// The active routine run (sprint 2, ROUT-4 to ROUT-10).
final runRepositoryProvider = Provider<RunRepository>(
  (ref) => DriftRunRepository(ref.watch(appDatabaseProvider)),
);

/// The active run, live; `null` when none.
final activeRunProvider = StreamProvider<ActiveRun?>(
  (ref) => ref.watch(runRepositoryProvider).watchActive(),
);

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => DriftBackupRepository(ref.watch(appDatabaseProvider)),
);

final bodyMeasurementRepositoryProvider = Provider<BodyMeasurementRepository>(
  (ref) => DriftBodyMeasurementRepository(ref.watch(appDatabaseProvider)),
);

final statisticsRepositoryProvider = Provider<StatisticsRepository>(
  (ref) => DriftStatisticsRepository(ref.watch(appDatabaseProvider)),
);

/// Every finished entry's instant, live (workouts for the streak and the
/// Statistics chart; no sets are loaded).
final finishedInstantsProvider = StreamProvider.autoDispose<List<EntryInstant>>(
  (ref) => ref.watch(statisticsRepositoryProvider).watchFinishedInstants(),
);

/// All drafts, oldest first, live: Home's banner (DRAFT-5) and the running
/// items of the lists (LIVE-1).
final draftsProvider = StreamProvider.autoDispose<List<EntryDetail>>(
  (ref) => ref.watch(entryRepositoryProvider).watchDrafts(),
);

/// Per-install state: the first-run flow and, from U9, hints (sprint 4).
final installStateRepositoryProvider = Provider<InstallStateRepository>(
  (ref) => DriftInstallStateRepository(ref.watch(appDatabaseProvider)),
);

/// The hints' seen flags, the first launch, the last export and the backup
/// reminder's snooze, live (U9).
final tutorialStateProvider = StreamProvider.autoDispose<TutorialState>(
  (ref) => ref.watch(installStateRepositoryProvider).watchTutorial(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => DriftSettingsRepository(ref.watch(appDatabaseProvider)),
);

/// Current settings; emits again whenever one changes.
final settingsProvider = StreamProvider<AppSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

/// Settings read once before the first frame (main.dart), so the first
/// frame already uses the saved theme. Defaults when not preloaded.
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => AppSettings.defaults,
);

/// Current settings: the live stream, or the preloaded value until it
/// emits.
final currentSettingsProvider = Provider<AppSettings>(
  (ref) =>
      ref.watch(settingsProvider).value ?? ref.watch(initialSettingsProvider),
);

/// One exercise, live (`null` if the id is unknown). Shared by the
/// exercise screen and the rest timer, so both see the same loaded value.
final exerciseByIdProvider = StreamProvider.autoDispose
    .family<Exercise?, String>(
      (ref, id) => ref.watch(exerciseRepositoryProvider).watchById(id),
    );
