import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/home_summary.dart';
import '../../domain/models/models.dart';

/// The latest workout's entries, newest first (HOME-1), live.
final latestWorkoutProvider = StreamProvider.autoDispose<List<EntryDetail>>(
  (ref) => ref.watch(entryRepositoryProvider).watchLatestWorkout(),
);

/// The routine completion the latest workout belongs to: by the run link
/// of its entries (HOME-1 (sprint 8)); for a workout saved before the link
/// existed, the most recent completion whose window contains the
/// workout's latest finish time (HOME-2', A44). `null` when none. Live,
/// and it keeps its last value while the workout changes (no flash of
/// "DETAILS").
final latestWorkoutRoutineProvider =
    StreamProvider.autoDispose<RoutineCompletion?>((ref) async* {
      final entries = await ref.watch(latestWorkoutProvider.future);
      final anchor = HomeSummary.latestFinishedAt(entries);
      if (anchor == null) {
        yield null;
        return;
      }
      yield* ref
          .watch(routineCompletionRepositoryProvider)
          .watchForWorkout(runIds: HomeSummary.runIds(entries), millis: anchor);
    });

/// All drafts, oldest first (DRAFT-5), live.
final draftsProvider = StreamProvider.autoDispose<List<EntryDetail>>(
  (ref) => ref.watch(entryRepositoryProvider).watchDrafts(),
);

/// Whether any visible exercise exists: picks the first-run button
/// (HOME-7).
final hasExercisesProvider = StreamProvider.autoDispose<bool>(
  (ref) => ref
      .watch(exerciseRepositoryProvider)
      .watchSummaries()
      .map((list) => list.isNotEmpty),
);
