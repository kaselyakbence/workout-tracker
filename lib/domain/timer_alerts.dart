import 'rest_timer.dart';

/// What to do with the background rest-timer notification (TIMER-6).
sealed class TimerAlertAction {
  const TimerAlertAction();
}

/// No notification should be pending.
final class CancelAlert extends TimerAlertAction {
  const CancelAlert();

  @override
  bool operator ==(Object other) => other is CancelAlert;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'CancelAlert()';
}

/// Leave whatever is pending alone: the timer finished while the app was
/// in the background, and its notification is due or already shown.
/// Cancelling now would race the alarm (found on the emulator).
final class KeepAlert extends TimerAlertAction {
  const KeepAlert();

  @override
  bool operator ==(Object other) => other is KeepAlert;

  @override
  int get hashCode => 1;

  @override
  String toString() => 'KeepAlert()';
}

/// A notification with sound at [atMillis]; [exact] when the user allowed
/// precise alarms, otherwise best-effort (may be late in Doze).
final class ScheduleAlert extends TimerAlertAction {
  const ScheduleAlert(this.atMillis, {required this.exact});

  final int atMillis;
  final bool exact;

  @override
  bool operator ==(Object other) =>
      other is ScheduleAlert &&
      other.atMillis == atMillis &&
      other.exact == exact;

  @override
  int get hashCode => Object.hash(atMillis, exact);

  @override
  String toString() => 'ScheduleAlert($atMillis, exact: $exact)';
}

/// The hint under the timer when background alerts are limited (TIMER-7).
enum TimerAlertHint {
  /// Notifications are off: no alert while the app is in the background.
  off,

  /// Notifications are on, precise alarms are not: alerts may be late.
  late,
}

/// Background alert rules (PRODUCT_SPEC TIMER-5..7, DECISIONS Phase 7).
///
/// The notification is pending only while the app is **not** in the
/// foreground and the timer is ticking: in the foreground the in-app sound
/// plays instead, so the user never hears two alerts. It is recomputed on
/// every timer change and every lifecycle change, which covers "rescheduled
/// or cancelled on adjust/reset/pause" (TIMER-6).
abstract final class TimerAlerts {
  static TimerAlertAction decide({
    required RestTimerState state,
    required int nowMillis,
    required bool inForeground,
    required bool notificationsAllowed,
    required bool exactAllowed,
  }) {
    // Reached zero while away (still running past its end, or settled to
    // a completed idle state, TIMER-9): the alert is due or shown.
    if (!inForeground && state.settle(nowMillis).completed) {
      return const KeepAlert();
    }
    if (inForeground || !notificationsAllowed || !state.isTicking(nowMillis)) {
      return const CancelAlert();
    }
    return ScheduleAlert(state.endsAtMillis!, exact: exactAllowed);
  }

  /// The hint to show while a timer runs, if any. Nothing before the user
  /// has been asked for notifications (TIMER-7: asked lazily).
  static TimerAlertHint? hint({
    required bool asked,
    required bool notificationsAllowed,
    required bool exactAllowed,
  }) {
    if (!asked) return null;
    if (!notificationsAllowed) return TimerAlertHint.off;
    if (!exactAllowed) return TimerAlertHint.late;
    return null;
  }
}
