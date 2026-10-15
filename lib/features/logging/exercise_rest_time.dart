import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/settings/app_settings.dart';

/// The rest time of an exercise (EX-14, TIMER-10): what its idle timer bar
/// shows and what Add set and play start with.
///
/// Phase S2 (DECISIONS): the exercise's own value is not stored yet; schema
/// v2 adds it in S4 and S5 wires it here. Until then a value set with idle
/// minus/plus (TIMER-3') is kept for this exercise in memory, for as long as
/// the app runs; otherwise it is the Settings default. Only this provider
/// changes in S5.
final exerciseRestSecondsProvider = Provider.family<int, String>((
  ref,
  exerciseId,
) {
  final own = ref.watch(_sessionRestProvider)[exerciseId];
  return own ?? ref.watch(currentSettingsProvider.select((s) => s.restSeconds));
});

/// Saves an exercise's rest time (idle minus/plus, TIMER-3').
final exerciseRestWriterProvider = Provider<ExerciseRestWriter>(
  ExerciseRestWriter.new,
);

class ExerciseRestWriter {
  ExerciseRestWriter(this._ref);

  final Ref _ref;

  /// Steps [exerciseId]'s rest time by [steps] × 15 s within 0:15..10:00.
  void adjust(String exerciseId, int steps) {
    final current = _ref.read(exerciseRestSecondsProvider(exerciseId));
    _ref
        .read(_sessionRestProvider.notifier)
        .put(exerciseId, RestTimerLimits.adjust(current, steps));
  }
}

final _sessionRestProvider = NotifierProvider<_SessionRest, Map<String, int>>(
  _SessionRest.new,
);

class _SessionRest extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const {};

  void put(String exerciseId, int seconds) =>
      state = {...state, exerciseId: seconds};
}
