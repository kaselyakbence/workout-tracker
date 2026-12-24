import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/rest_timer.dart';
import '../../domain/timer_alerts.dart';
import '../../features/logging/rest_timer_controller.dart';
import '../providers.dart';
import 'timer_notifications.dart';

/// Background-alert permissions as last checked (TIMER-7), and whether a
/// background notification is pending right now.
typedef TimerAlertStatus = ({
  bool asked,
  bool notificationsAllowed,
  bool exactAllowed,
  bool pending,
});

final timerAlertStatusProvider =
    NotifierProvider<TimerAlertStatusController, TimerAlertStatus>(
      TimerAlertStatusController.new,
    );

class TimerAlertStatusController extends Notifier<TimerAlertStatus> {
  @override
  TimerAlertStatus build() => (
    asked: false,
    notificationsAllowed: false,
    exactAllowed: false,
    pending: false,
  );

  TimerNotifier get _notifier => ref.read(timerNotifierProvider);

  /// Re-reads both permissions (they can change in system settings).
  Future<void> refresh() async {
    final notifications = await _notifier.notificationsAllowed();
    final exact = await _notifier.exactAllowed();
    state = (
      asked: state.asked || notifications,
      notificationsAllowed: notifications,
      exactAllowed: exact,
      pending: state.pending,
    );
  }

  /// Asks for notifications once, when the first timer starts (TIMER-7).
  Future<void> askOnce() async {
    if (state.asked || _asking) return;
    _asking = true;
    await _notifier.requestNotifications();
    // Only now "asked": no hint while the system prompt is still open.
    state = (
      asked: true,
      notificationsAllowed: state.notificationsAllowed,
      exactAllowed: state.exactAllowed,
      pending: state.pending,
    );
    await refresh();
    _asking = false;
  }

  bool _asking = false;

  /// The hint's action: opens "Alarms & reminders" for this app.
  Future<void> requestExact() => _notifier.requestExact();

  void setPending(bool pending) => state = (
    asked: state.asked,
    notificationsAllowed: state.notificationsAllowed,
    exactAllowed: state.exactAllowed,
    pending: pending,
  );
}

/// Keeps the background rest-timer notification in step with the timer
/// and the app lifecycle (TIMER-5..7): pending only while the app is in
/// the background and the timer ticks (see `TimerAlerts.decide`). Also
/// keeps the ongoing countdown (TIMER-12, `TimerAlerts.ongoing`).
class TimerAlertsWatcher extends ConsumerStatefulWidget {
  const TimerAlertsWatcher({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TimerAlertsWatcher> createState() => _TimerAlertsWatcherState();
}

class _TimerAlertsWatcherState extends ConsumerState<TimerAlertsWatcher>
    with WidgetsBindingObserver {
  bool _foreground = true;
  TimerAlertAction _last = const CancelAlert();

  /// Null until the first sync, which always applies: it clears a
  /// countdown left behind by a process that was killed.
  OngoingAction? _lastOngoing;
  String? _lastTitle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    unawaited(_refreshAndSync());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) return;
    _foreground = foreground;
    if (foreground) ref.read(restTimerProvider.notifier).onResumed();
    // Settings may have changed while away (notifications, alarms).
    unawaited(foreground ? _refreshAndSync() : _sync());
  }

  Future<void> _refreshAndSync() async {
    await ref.read(timerAlertStatusProvider.notifier).refresh();
    await _sync();
  }

  Future<void> _onTimer(RestTimerState? before, RestTimerState after) async {
    final now = ref.read(clockProvider).now().millisecondsSinceEpoch;
    if (after.isTicking(now) && (before == null || !before.isTicking(now))) {
      await ref.read(timerAlertStatusProvider.notifier).askOnce();
    }
    await _sync();
  }

  Future<void> _sync() async {
    if (!mounted) return;
    await _syncOngoing();
    if (!mounted) return;
    final status = ref.read(timerAlertStatusProvider);
    final action = TimerAlerts.decide(
      state: ref.read(restTimerProvider),
      nowMillis: ref.read(clockProvider).now().millisecondsSinceEpoch,
      inForeground: _foreground,
      notificationsAllowed: status.notificationsAllowed,
      exactAllowed: status.exactAllowed,
    );
    if (action == _last || action is KeepAlert) return;
    _last = action;
    final notifier = ref.read(timerNotifierProvider);
    switch (action) {
      case ScheduleAlert(:final atMillis, :final exact):
        await notifier.schedule(atMillis, exact: exact);
      case CancelAlert():
        await notifier.cancel();
      case KeepAlert():
        return;
    }
    if (mounted) {
      ref
          .read(timerAlertStatusProvider.notifier)
          .setPending(action is ScheduleAlert);
    }
  }

  /// The countdown in the shade (TIMER-12), whether the app is open or
  /// not. Its title is the exercise of the rest, read from the exercise
  /// screen's live stream (that screen started the timer, so it is loaded).
  Future<void> _syncOngoing() async {
    final now = ref.read(clockProvider).now().millisecondsSinceEpoch;
    final action = TimerAlerts.ongoing(
      state: ref.read(restTimerProvider),
      nowMillis: now,
      notificationsAllowed: ref
          .read(timerAlertStatusProvider)
          .notificationsAllowed,
    );
    final notifier = ref.read(timerNotifierProvider);
    switch (action) {
      case ShowOngoing(:final endsAtMillis):
        final id = ref.read(restTimerProvider.notifier).exerciseId;
        final name = id == null
            ? null
            : ref.read(exerciseByIdProvider(id)).value?.name;
        // Keep the known title if the stream is not loaded right now.
        final title = name == null && _lastOngoing is ShowOngoing
            ? _lastTitle!
            : Strings.restCountdownTitle(name);
        if (action == _lastOngoing && title == _lastTitle) return;
        _lastOngoing = action;
        _lastTitle = title;
        await notifier.showOngoing(endsAtMillis, nowMillis: now, title: title);
      case HideOngoing():
        if (action == _lastOngoing) return;
        _lastOngoing = action;
        await notifier.hideOngoing();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(restTimerProvider, (before, after) {
      unawaited(_onTimer(before, after));
    });
    return widget.child;
  }
}
