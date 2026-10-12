import 'settings/app_settings.dart';

enum RestTimerStatus { idle, running, paused }

/// The rest timer as an immutable value (PRODUCT_SPEC TIMER-1..5).
///
/// Time is never counted down by a ticker: a running timer stores only
/// `endsAt`, and the remaining time is derived from "now". So it stays
/// right after the app was in the background or the screen was left.
/// All methods take `nowMillis` from the injected Clock.
final class RestTimerState {
  const RestTimerState._({
    required this.status,
    required this.durationMs,
    required this.customized,
    this.endsAtMillis,
    this.pausedRemainingMs,
  });

  /// Idle with the Settings default (TIMER-1, TIMER-4).
  factory RestTimerState.idle(int defaultSeconds) => RestTimerState._(
    status: RestTimerStatus.idle,
    durationMs: RestTimerLimits.normalize(defaultSeconds) * 1000,
    customized: false,
  );

  static const _minMs = RestTimerLimits.minSeconds * 1000;
  static const _maxMs = RestTimerLimits.maxSeconds * 1000;
  static const _stepMs = RestTimerLimits.stepSeconds * 1000;

  final RestTimerStatus status;

  /// The length used for the next start.
  final int durationMs;

  /// The duration was changed with minus/plus, so a new Settings default
  /// no longer replaces it until Reset.
  final bool customized;
  final int? endsAtMillis;
  final int? pausedRemainingMs;

  RestTimerState _copy({
    RestTimerStatus? status,
    int? durationMs,
    bool? customized,
    int? endsAtMillis,
    int? pausedRemainingMs,
  }) => RestTimerState._(
    status: status ?? this.status,
    durationMs: durationMs ?? this.durationMs,
    customized: customized ?? this.customized,
    endsAtMillis: endsAtMillis,
    pausedRemainingMs: pausedRemainingMs,
  );

  /// Milliseconds left: the full duration when idle, 0 once done.
  int remainingMs(int nowMillis) => switch (status) {
    RestTimerStatus.idle => durationMs,
    RestTimerStatus.paused => pausedRemainingMs!,
    RestTimerStatus.running =>
      endsAtMillis! - nowMillis > 0 ? endsAtMillis! - nowMillis : 0,
  };

  /// Whole seconds to show, rounded up (so it reads 00:01 until it ends).
  int displaySeconds(int nowMillis) => (remainingMs(nowMillis) + 999) ~/ 1000;

  /// Running and reached zero.
  bool isDone(int nowMillis) =>
      status == RestTimerStatus.running && nowMillis >= endsAtMillis!;

  /// Counting down right now (not paused, idle or done).
  bool isTicking(int nowMillis) =>
      status == RestTimerStatus.running && nowMillis < endsAtMillis!;

  /// Play: resume a paused timer, otherwise start a fresh run.
  RestTimerState start(int nowMillis) => switch (status) {
    RestTimerStatus.paused => _copy(
      status: RestTimerStatus.running,
      endsAtMillis: nowMillis + pausedRemainingMs!,
    ),
    _ => restart(nowMillis),
  };

  /// A fresh run with the current duration (TIMER-1: every Add set).
  RestTimerState restart(int nowMillis) => _copy(
    status: RestTimerStatus.running,
    endsAtMillis: nowMillis + durationMs,
  );

  RestTimerState pause(int nowMillis) => isTicking(nowMillis)
      ? _copy(
          status: RestTimerStatus.paused,
          pausedRemainingMs: remainingMs(nowMillis),
        )
      : this;

  /// Minus/plus by 15 s (TIMER-3): changes the remaining time when running
  /// or paused, otherwise the duration of the next start. Limits are
  /// 0:15..10:00, but a step never moves the value the wrong way (minus
  /// on 0:10 left stays 0:10).
  RestTimerState adjust(int steps, int nowMillis) {
    int stepped(int value) {
      final next = value + steps * _stepMs;
      if (steps < 0) {
        return next < _minMs ? (value < _minMs ? value : _minMs) : next;
      }
      return next > _maxMs ? (value > _maxMs ? value : _maxMs) : next;
    }

    if (isDone(nowMillis) || status == RestTimerStatus.idle) {
      return _copy(
        status: RestTimerStatus.idle,
        durationMs: stepped(durationMs),
        customized: true,
      );
    }
    final remaining = stepped(remainingMs(nowMillis));
    return status == RestTimerStatus.paused
        ? _copy(pausedRemainingMs: remaining)
        : _copy(endsAtMillis: nowMillis + remaining);
  }

  /// Stop and go back to the Settings default (TIMER-4).
  RestTimerState reset(int defaultSeconds) =>
      RestTimerState.idle(defaultSeconds);

  /// Follow a changed Settings default while idle and not customized.
  RestTimerState withDefault(int defaultSeconds) =>
      status == RestTimerStatus.idle && !customized
      ? RestTimerState.idle(defaultSeconds)
      : this;
}
