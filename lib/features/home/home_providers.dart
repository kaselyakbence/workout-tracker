import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/models/models.dart';

/// The latest workout's entries, newest first (HOME-1), live.
final latestWorkoutProvider = StreamProvider.autoDispose<List<EntryDetail>>(
  (ref) => ref.watch(entryRepositoryProvider).watchLatestWorkout(),
);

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
