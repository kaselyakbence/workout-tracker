import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/models/models.dart';

/// The Cardio list (CARDIO-2): visible activities, live.
final cardioSummariesProvider =
    StreamProvider.autoDispose<List<ExerciseSummary>>(
      (ref) => ref
          .watch(exerciseRepositoryProvider)
          .watchCardioSummaries(hidden: false),
    );

/// Hidden cardio activities, alphabetical (Hidden items, CARDIO-13).
final hiddenCardioSummariesProvider =
    StreamProvider.autoDispose<List<ExerciseSummary>>(
      (ref) => ref
          .watch(exerciseRepositoryProvider)
          .watchCardioSummaries(hidden: true),
    );

/// An activity's fields, hidden included, in display order (CARDIO-4).
final cardioFieldsProvider = StreamProvider.autoDispose
    .family<List<CardioField>, String>(
      (ref, exerciseId) =>
          ref.watch(cardioFieldRepositoryProvider).watchFields(exerciseId),
    );

/// Finished sessions of one activity, newest first (CARDIO-8, CARDIO-9).
final cardioHistoryProvider = StreamProvider.autoDispose
    .family<List<EntryDetail>, String>(
      (ref, exerciseId) => ref
          .watch(entryRepositoryProvider)
          .watchFinishedForExercise(exerciseId),
    );
