import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/models/models.dart';

/// All routines, oldest first (ROUT-2).
final routinesProvider = StreamProvider.autoDispose<List<Routine>>(
  (ref) => ref.watch(routineRepositoryProvider).watchAll(),
);

final _visibleSummariesProvider =
    StreamProvider.autoDispose<List<ExerciseSummary>>(
      (ref) => ref.watch(exerciseRepositoryProvider).watchSummaries(),
    );

final _hiddenSummariesProvider =
    StreamProvider.autoDispose<List<ExerciseSummary>>(
      (ref) => ref.watch(exerciseRepositoryProvider).watchHiddenSummaries(),
    );

final _cardioProvider = StreamProvider.autoDispose<List<ExerciseSummary>>(
  (ref) =>
      ref.watch(exerciseRepositoryProvider).watchCardioSummaries(hidden: false),
);

final _hiddenCardioProvider = StreamProvider.autoDispose<List<ExerciseSummary>>(
  (ref) =>
      ref.watch(exerciseRepositoryProvider).watchCardioSummaries(hidden: true),
);

/// Every exercise's summary by id, hidden ones included (a routine can
/// hold a hidden exercise, ROUT-3), cardio activities too (CARDIO-12).
/// `null` while loading.
final exerciseSummariesProvider =
    Provider.autoDispose<Map<String, ExerciseSummary>?>((ref) {
      final lists = [
        ref.watch(_visibleSummariesProvider).value,
        ref.watch(_hiddenSummariesProvider).value,
        ref.watch(_cardioProvider).value,
        ref.watch(_hiddenCardioProvider).value,
      ];
      if (lists.any((l) => l == null)) return null;
      return {
        for (final l in lists)
          for (final s in l!) s.exercise.id: s,
      };
    });

/// The visible cardio activities in the Cardio list order (CARDIO-2), for
/// the pickers' Cardio group (CARDIO-12).
final visibleCardioProvider = Provider.autoDispose<List<ExerciseSummary>?>(
  (ref) => ref.watch(_cardioProvider).value,
);

/// The visible exercises in the Exercises list order (EX-8), for the
/// pickers.
final visibleSummariesProvider = Provider.autoDispose<List<ExerciseSummary>?>(
  (ref) => ref.watch(_visibleSummariesProvider).value,
);
