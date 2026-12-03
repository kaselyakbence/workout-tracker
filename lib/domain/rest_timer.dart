import 'settings/app_settings.dart';

enum RestTimerStatus { idle, running, paused }

/// The rest timer as an immutable value (PRODUCT_SPEC TIMER-1' to TIMER-11).
///
/// Time is never counted down by a ticker: a running timer stores only
/// `endsAt`, and the remaining time is derived from "now". So it stays
/// right after the app was in the background or the screen was left.
/// All methods take `nowMillis` from the injected Clock.
///
/// Sprint 2: the timer no longer holds a duration of its own. While idle
/// it shows the **rest time of the open exercise** (TIMER-10), which the
/// caller passes in; starting takes that rest time too. There is no
/// "done" state: a run that reaches zero reads as idle (TIMER-9), and
/// [settle] turns it into an idle state that remembers it **completed**,
/// so a background alert that is due is kept (TimerAlerts.decide).
final class RestTimerState {
  const RestTimerState.idle({this.completedAtMillis})
    : status = RestTimerStatus.idle,
      endsAtMillis = null,
      pausedRemainingMs = null;

  const RestTimerState._({
    required this.status,
    this.endsAtMillis,
    this.pausedRemainingMs,
  }) : completedAtMillis = null;

  static const _minMs = RestTimerLimits.minSeconds * 1000;
  static const _maxMs = RestTimerLimits.maxSeconds * 1000;
  static const _stepMs = RestTimerLimits.stepSeconds * 1000;

  final RestTimerStatus status;
  final int? endsAtMillis;
  final int? pausedRemainingMs;

  /// Set on an idle timer that got there by reaching zero (TIMER-9), not
  /// by Reset or Finish: when its run ended.
  final int? completedAtMillis;

  /// Idle because the last run reached zero.
  bool get completed =>
      status == RestTimerStatus.idle && completedAtMillis != null;

  /// A run whose end has passed becomes idle (TIMER-9). Everything else is
  /// returned unchanged.
  RestTimerState settle(int nowMillis) =>
      status == RestTimerStatus.running && nowMillis >= endsAtMillis!
      ? RestTimerState.idle(completedAtMillis: endsAtMillis)
      : this;

  /// Counting down right now (not paused or idle).
  bool isTicking(int nowMillis) =>
      status == RestTimerStatus.running && nowMillis < endsAtMillis!;

  /// Idle, including a run that has reached zero.
  bool isIdle(int nowMillis) =>
      settle(nowMillis).status == RestTimerStatus.idle;

  /// Whole seconds to show, rounded up (so it reads 00:01 until it ends).
  /// Idle shows [restSeconds], the open exercise's rest time (TIMER-10),
  /// so the bar never stays at 00:00 (TIMER-9).
  int displaySeconds(int nowMillis, {required int restSeconds}) {
    final t = settle(nowMillis);
    return switch (t.status) {
      RestTimerStatus.idle => restSeconds,
      RestTimerStatus.paused => (t.pausedRemainingMs! + 999) ~/ 1000,
      RestTimerStatus.running => (t.endsAtMillis! - nowMillis + 999) ~/ 1000,
    };
  }

  /// Play: resume a paused timer, otherwise start a run of [restSeconds].
  RestTimerState start(int nowMillis, {required int restSeconds}) =>
      switch (settle(nowMillis).status) {
        RestTimerStatus.paused => RestTimerState._(
          status: RestTimerStatus.running,
          endsAtMillis: nowMillis + pausedRemainingMs!,
        ),
        _ => restart(nowMillis, restSeconds: restSeconds),
      };

  /// A fresh run of [restSeconds] (TIMER-1': Add set, when auto-start is
  /// on). The rest time is used exactly as stored (a typed 1:07 runs 1:07,
  /// POP-4); 0:00 means no rest, so the timer stays idle.
  RestTimerState restart(int nowMillis, {required int restSeconds}) {
    final seconds = restSeconds.clamp(0, RestTimerLimits.exerciseMaxSeconds);
    return seconds == 0
        ? const RestTimerState.idle()
        : RestTimerState._(
            status: RestTimerStatus.running,
            endsAtMillis: nowMillis + seconds * 1000,
          );
  }

  /// Add set, when auto-start is on (TIMER-1 (sprint 7), FIX-52): a fresh
  /// run of [restSeconds] only when the timer is idle or at zero; a running
  /// timer, or a paused one with time left, is returned unchanged.
  RestTimerState afterSet(int nowMillis, {required int restSeconds}) {
    final t = settle(nowMillis);
    final keep = switch (t.status) {
      RestTimerStatus.running => true,
      RestTimerStatus.paused => t.pausedRemainingMs! > 0,
      RestTimerStatus.idle => false,
    };
    return keep ? this : restart(nowMillis, restSeconds: restSeconds);
  }

  RestTimerState pause(int nowMillis) => isTicking(nowMillis)
      ? RestTimerState._(
          status: RestTimerStatus.paused,
          pausedRemainingMs: endsAtMillis! - nowMillis,
        )
      : this;

  /// Minus/plus by 15 s on a running or paused timer: a one-off change of
  /// the remaining time (TIMER-3'). Limits are 0:15..10:00, but a step
  /// never moves the value the wrong way (minus on 0:10 left stays 0:10).
  /// An idle timer is unchanged: idle −/+ steps the exercise's rest time
  /// instead ([RestTimerLimits.adjust], saved by the caller).
  RestTimerState adjust(int steps, int nowMillis) {
    final t = settle(nowMillis);
    if (t.status == RestTimerStatus.idle) return t;
    int stepped(int value) {
      final next = value + steps * _stepMs;
      if (steps < 0) {
        return next < _minMs ? (value < _minMs ? value : _minMs) : next;
      }
      return next > _maxMs ? (value > _maxMs ? value : _maxMs) : next;
    }

    return t.status == RestTimerStatus.paused
        ? RestTimerState._(
            status: RestTimerStatus.paused,
            pausedRemainingMs: stepped(t.pausedRemainingMs!),
          )
        : RestTimerState._(
            status: RestTimerStatus.running,
            endsAtMillis: nowMillis + stepped(t.endsAtMillis! - nowMillis),
          );
  }

  /// A typed time left (POP-4): a running timer runs on with [seconds]
  /// left from now, a paused one stays paused with [seconds] left; 0:00
  /// stops it (no rest). An idle timer (or one at zero) is unchanged: the
  /// caller saves the exercise's rest time instead.
  RestTimerState setRemaining(int seconds, int nowMillis) {
    final t = settle(nowMillis);
    if (t.status == RestTimerStatus.idle) return t;
    final ms = seconds.clamp(0, RestTimerLimits.exerciseMaxSeconds) * 1000;
    if (ms == 0) return const RestTimerState.idle();
    return t.status == RestTimerStatus.paused
        ? RestTimerState._(
            status: RestTimerStatus.paused,
            pausedRemainingMs: ms,
          )
        : RestTimerState._(
            status: RestTimerStatus.running,
            endsAtMillis: nowMillis + ms,
          );
  }

  /// Stop and go idle (TIMER-4', and Finish exercise, TIMER-11). Idle then
  /// shows the open exercise's rest time; nothing saved changes.
  RestTimerState reset() => const RestTimerState.idle();
}
