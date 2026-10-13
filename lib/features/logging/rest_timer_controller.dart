import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/services/alert_sound.dart';
import '../../app/services/timer_alerts_watcher.dart';
import '../../data/providers.dart';
import '../../domain/rest_timer.dart';

/// The app-global rest timer (TIMER-5): one instance for the whole app, so
/// it keeps running when the Log screen is left. State is a
/// [RestTimerState] (endsAt-based); this controller only adds the side
/// effects: the completion sound and Settings-default updates.
///
/// (React analogy: a context-level store with an effect that fires at
/// `endsAt`.)
final restTimerProvider = NotifierProvider<RestTimerController, RestTimerState>(
  RestTimerController.new,
);

class RestTimerController extends Notifier<RestTimerState> {
  Timer? _doneTimer;

  int get _now => ref.read(clockProvider).now().millisecondsSinceEpoch;

  @override
  RestTimerState build() {
    ref.onDispose(() => _doneTimer?.cancel());
    // A new Settings default applies while the timer is idle and untouched.
    ref.listen(
      currentSettingsProvider.select((s) => s.restSeconds),
      (_, seconds) => _set(state.withDefault(seconds)),
    );
    return RestTimerState.idle(ref.read(currentSettingsProvider).restSeconds);
  }

  int get _defaultSeconds => ref.read(currentSettingsProvider).restSeconds;

  /// Play / pause button.
  void toggle() =>
      _set(state.isTicking(_now) ? state.pause(_now) : state.start(_now));

  /// Called by Add set (TIMER-1).
  void restart() => _set(state.restart(_now));

  void adjust(int steps) => _set(state.adjust(steps, _now));

  void reset() => _set(state.reset(_defaultSeconds));

  void _set(RestTimerState next) {
    state = next;
    _schedule();
  }

  /// One timer at `endsAt` for the sound; nothing ticks in between.
  void _schedule() {
    _doneTimer?.cancel();
    if (!state.isTicking(_now)) return;
    final endsAt = state.endsAtMillis!;
    _doneTimer = Timer(Duration(milliseconds: endsAt - _now), () {
      if (state.endsAtMillis != endsAt) return; // adjusted meanwhile
      // In the background the scheduled notification makes the sound;
      // playing here too would alert twice (TIMER-6).
      if (!ref.read(timerAlertStatusProvider).pending) {
        unawaited(ref.read(alertSoundProvider).play());
      }
      // Re-emit so listeners repaint the finished (00:00) state.
      state = state;
      ref.notifyListeners();
    });
  }
}
