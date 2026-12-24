import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/services/alert_sound.dart';
import '../../app/services/timer_alerts_watcher.dart';
import '../../domain/rest_timer.dart';

/// The app-global rest timer (TIMER-5): one instance for the whole app, so
/// it keeps running when the Log screen is left. State is a
/// [RestTimerState] (endsAt-based); this controller only adds the side
/// effect at zero: the completion sound, then idle (TIMER-9).
///
/// The rest time to start with is the open exercise's (TIMER-10), so the
/// callers pass it in (`exerciseRestSecondsProvider`).
///
/// (React analogy: a context-level store with an effect that fires at
/// `endsAt`.)
final restTimerProvider = NotifierProvider<RestTimerController, RestTimerState>(
  RestTimerController.new,
);

class RestTimerController extends Notifier<RestTimerState> {
  Timer? _doneTimer;

  /// The exercise the current rest belongs to (the one whose screen last
  /// started or resumed it): the ongoing notification's title (TIMER-12).
  String? get exerciseId => _exerciseId;
  String? _exerciseId;

  int get _now => ref.read(clockProvider).now().millisecondsSinceEpoch;

  @override
  RestTimerState build() {
    ref.onDispose(() => _doneTimer?.cancel());
    return const RestTimerState.idle();
  }

  /// Play / pause button.
  void toggle({required int restSeconds, String? exerciseId}) {
    if (state.isTicking(_now)) {
      _set(state.pause(_now));
    } else {
      _exerciseId = exerciseId ?? _exerciseId;
      _set(state.start(_now, restSeconds: restSeconds));
    }
  }

  /// Add set, when auto-start is on (TIMER-1', TIMER-1 (sprint 7)): starts
  /// only an idle timer or one at zero; a running or paused one is left
  /// alone (FIX-52).
  void afterSet({required int restSeconds, String? exerciseId}) {
    final next = state.afterSet(_now, restSeconds: restSeconds);
    if (identical(next, state)) return;
    _exerciseId = exerciseId ?? _exerciseId;
    _set(next);
  }

  /// Minus/plus on a running or paused timer: one-off (TIMER-3'). Idle
  /// minus/plus changes the exercise's rest time instead.
  void adjust(int steps) => _set(state.adjust(steps, _now));

  /// A typed time left (POP-4): a running or paused timer takes [seconds]
  /// from now; 0:00 stops it. An idle timer is unchanged.
  void setRemaining(int seconds) => _set(state.setRemaining(seconds, _now));

  /// Reset (TIMER-4') and Finish exercise (TIMER-11).
  void reset() => _set(state.reset());

  /// The app is in front again: the phone may have slept, and Dart's
  /// timers stand still meanwhile, so the end is timed anew. One that
  /// passed is not sounded late.
  void onResumed() {
    final endsAt = state.endsAtMillis;
    if (endsAt == null) return;
    if (state.isTicking(_now)) {
      _schedule();
    } else {
      _doneTimer?.cancel();
      state = RestTimerState.idle(completedAtMillis: endsAt);
    }
  }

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
      // Back to idle, remembering that it completed (TIMER-9), so a due
      // background alert is kept (TimerAlerts.decide).
      state = RestTimerState.idle(completedAtMillis: endsAt);
    });
  }
}
