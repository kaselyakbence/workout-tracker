import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/routes.dart';
import '../../app/services/timer_alerts_watcher.dart';
import '../../app/services/timer_notifications.dart';
import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/hold.dart';
import '../../domain/timer_alerts.dart';
import '../routines/routine_providers.dart';
import '../routines/run_flow.dart';
import 'hold_controller.dart';

/// Keeps the hold's notifications in step with the hold and the app
/// lifecycle (TIME-12 (sprint 8), `HoldAlerts`), answers their taps (the
/// Stop action stops the hold and shows the result view, A96) and, after
/// the app was killed during a hold, shows the stopwatch again (TIME-13,
/// A97).
class HoldWatcher extends ConsumerStatefulWidget {
  const HoldWatcher({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<HoldWatcher> createState() => _HoldWatcherState();
}

class _HoldWatcherState extends ConsumerState<HoldWatcher>
    with WidgetsBindingObserver {
  bool _foreground = true;
  StreamSubscription<HoldTap>? _taps;

  /// To the end of the lead-in, when the ongoing notification appears
  /// (TIME-20). If Android paused the app, it appears when it runs again
  /// (Q104).
  Timer? _atStart;

  /// Null until the first sync, which always applies: it clears what a
  /// killed process left in the shade.
  TimerAlertAction? _lastGoal;
  ({int? start, String body, String title})? _lastOngoing;

  /// The exercise names the notifications use, by id.
  final _names = <String, String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _taps = ref.read(timerNotifierProvider).holdTaps.listen(_onTap);
    unawaited(_startup());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_taps?.cancel());
    _atStart?.cancel();
    super.dispose();
  }

  Future<void> _startup() async {
    final controller = ref.read(holdProvider.notifier);
    await controller.restored;
    if (!mounted) return;
    final tap = await ref.read(timerNotifierProvider).launchHoldTap();
    if (!mounted) return;
    if (tap != null) {
      _onTap(tap, launching: true);
    } else if (ref.read(holdProvider) != null) {
      unawaited(_open(launching: true));
    }
    await _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) return;
    _foreground = foreground;
    if (foreground) ref.read(holdProvider.notifier).onResumed();
    unawaited(_sync());
  }

  void _onTap(HoldTap tap, {bool launching = false}) {
    if (!mounted || ref.read(holdProvider) == null) return;
    if (tap == HoldTap.stop) ref.read(holdProvider.notifier).stop();
    unawaited(_open(launching: launching));
  }

  /// Shows the stopwatch over its exercise's Log, so Add and minimize
  /// return there (TIME-10). In a routine run that is the Log as the run
  /// opens it, so Finish goes on to NEXT UP (ROUT-18); after a start of the
  /// app ([launching]) the run's page is under it.
  Future<void> _open({required bool launching}) async {
    final active = await ref.read(runRepositoryProvider).active();
    if (!mounted) return;
    final hold = ref.read(holdProvider);
    if (hold == null) return;
    final id = hold.exerciseId;
    final router = ref.read(routerProvider);
    final config = router.routerDelegate.currentConfiguration;
    final top = config.lastOrNull;
    final uri = top is ImperativeRouteMatch ? top.matches.uri : config.uri;
    if (uri.path == Routes.stopwatch) return;
    final onItsLog =
        uri.path == Routes.exercise(id) || Routes.supersetIds(uri).contains(id);
    if (!onItsLog) {
      final item = active?.run.items
          .where((i) => i.exerciseId == id)
          .firstOrNull;
      if (item != null && launching) router.go(Routes.routineRun);
      unawaited(
        router.push<void>(
          item == null
              ? Routes.exercise(id)
              : runItemLocation(
                  active!,
                  item,
                  cardio: cardioIdsOf(ref.read(exerciseSummariesProvider)),
                ),
        ),
      );
    }
    unawaited(router.push<void>(Routes.stopwatch));
  }

  Future<String> _name(String exerciseId) async {
    final known = _names[exerciseId];
    if (known != null) return known;
    final exercise = await ref
        .read(exerciseRepositoryProvider)
        .byId(exerciseId);
    return _names[exerciseId] = exercise?.name ?? '';
  }

  Future<void> _sync() async {
    if (!mounted) return;
    final hold = ref.read(holdProvider);
    final status = ref.read(timerAlertStatusProvider);
    final now = ref.read(clockProvider).now().millisecondsSinceEpoch;
    final name = hold == null ? '' : await _name(hold.exerciseId);
    if (!mounted || hold != ref.read(holdProvider)) return;
    final notifier = ref.read(timerNotifierProvider);

    _atStart?.cancel();
    final leadIn = hold?.leadInMillis(now) ?? 0;
    if (leadIn > 0) {
      _atStart = Timer(
        Duration(milliseconds: leadIn),
        () => unawaited(_sync()),
      );
    }

    final start = HoldAlerts.ongoing(
      hold: hold,
      nowMillis: now,
      notificationsAllowed: status.notificationsAllowed,
    );
    final goal = hold == null ? '' : formatHold(hold.goalSeconds);
    final ongoing = (
      start: start,
      body: hold == null || !hold.hasGoal
          ? Strings.noTarget
          : Strings.holdOf(goal),
      title: Strings.holdNotificationTitle(name),
    );
    if (ongoing != _lastOngoing) {
      _lastOngoing = ongoing;
      if (start == null) {
        await notifier.hideHold();
      } else {
        await notifier.showHold(
          startedAtMillis: start,
          title: ongoing.title,
          body: ongoing.body,
        );
      }
    }

    final action = HoldAlerts.decide(
      hold: hold,
      nowMillis: now,
      inForeground: _foreground,
      notificationsAllowed: status.notificationsAllowed,
      exactAllowed: status.exactAllowed,
    );
    if (action is KeepAlert || action == _lastGoal) return;
    _lastGoal = action;
    switch (action) {
      case ScheduleAlert(:final atMillis, :final exact):
        await notifier.scheduleHoldGoal(
          atMillis,
          exact: exact,
          title: Strings.holdGoalTitle(name, goal),
        );
      case CancelAlert():
        await notifier.cancelHoldGoal();
      case KeepAlert():
        return;
    }
    if (mounted) {
      ref.read(holdProvider.notifier).goalAlertPending =
          action is ScheduleAlert;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(holdProvider, (_, _) => unawaited(_sync()));
    // A changed permission (system settings) shows or hides them.
    ref.listen(timerAlertStatusProvider, (_, _) => unawaited(_sync()));
    return widget.child;
  }
}
