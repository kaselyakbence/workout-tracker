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

/// Every exercise's summary by id, hidden ones included (a routine can
/// hold a hidden exercise, ROUT-3). `null` while loading.
final exerciseSummariesProvider =
    Provider.autoDispose<Map<String, ExerciseSummary>?>((ref) {
      final visible = ref.watch(_visibleSummariesProvider).value;
      final hidden = ref.watch(_hiddenSummariesProvider).value;
      if (visible == null || hidden == null) return null;
      return {
        for (final s in [...visible, ...hidden]) s.exercise.id: s,
      };
    });

/// The visible exercises in the Exercises list order (EX-8), for the
/// pickers.
final visibleSummariesProvider = Provider.autoDispose<List<ExerciseSummary>?>(
  (ref) => ref.watch(_visibleSummariesProvider).value,
);
