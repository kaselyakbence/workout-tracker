import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/settings/app_settings.dart';

/// The rest time of an exercise (EX-14, TIMER-10): its own stored value,
/// else the Settings default. It is what its idle timer bar shows and what
/// Add set and play start with.
final exerciseRestSecondsProvider = Provider.autoDispose.family<int, String>((
  ref,
  exerciseId,
) {
  final settings = ref.watch(currentSettingsProvider);
  final exercise = ref.watch(exerciseByIdProvider(exerciseId)).value;
  return exercise?.effectiveRestSeconds(settings) ?? settings.restSeconds;
});

/// Saves an exercise's rest time (idle minus/plus, TIMER-3').
final exerciseRestWriterProvider = Provider<ExerciseRestWriter>(
  ExerciseRestWriter.new,
);

class ExerciseRestWriter {
  ExerciseRestWriter(this._ref);

  final Ref _ref;

  /// Steps [exerciseId]'s rest time by [steps] × 15 s within 0:15..10:00
  /// and stores it as the exercise's own value (EX-14).
  Future<void> adjust(String exerciseId, int steps) {
    final current = _ref.read(exerciseRestSecondsProvider(exerciseId));
    return _ref
        .read(exerciseRepositoryProvider)
        .setRestSeconds(exerciseId, RestTimerLimits.adjust(current, steps));
  }

  /// Stores a typed rest time (POP-4) as [exerciseId]'s own value, kept
  /// exactly: 0:00 (no rest) to 59:59.
  Future<void> set(String exerciseId, int seconds) => _ref
      .read(exerciseRepositoryProvider)
      .setRestSeconds(
        exerciseId,
        seconds.clamp(0, RestTimerLimits.exerciseMaxSeconds),
      );
}
