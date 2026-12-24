import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/run_sessions.dart';

/// The latest workout, split by routine run (HOME-14, HOME-15), live.
final latestWorkoutProvider = StreamProvider.autoDispose<SessionsByRun>(
  (ref) => ref.watch(entryRepositoryProvider).watchLatestWorkout(),
);

/// Whether any visible exercise exists: picks the first-run button
/// (HOME-7).
final hasExercisesProvider = StreamProvider.autoDispose<bool>(
  (ref) => ref
      .watch(exerciseRepositoryProvider)
      .watchSummaries()
      .map((list) => list.isNotEmpty),
);
