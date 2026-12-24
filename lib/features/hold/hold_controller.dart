import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/services/alert_sound.dart';
import '../../app/services/timer_alerts_watcher.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/hold.dart';
import '../../domain/models/models.dart';
import '../logging/exercise_rest_time.dart';
import '../logging/rest_timer_controller.dart';

/// The hold on the stopwatch (TIME-5 to TIME-13 (sprint 8)): one for the
/// whole app, so it keeps running when the stopwatch is minimized or the
/// Log is left, like the rest timer. State is a [Hold] (timestamps from
/// the Clock); this controller adds the side effects: the sounds before
/// and at the goal, the stored copy (TIME-13, A97) and Add.
final holdProvider = NotifierProvider<HoldController, Hold?>(
  HoldController.new,
);

class HoldController extends Notifier<Hold?> {
  Timer? _soundTimer;
  final _restored = Completer<void>();

  /// Done once the stored hold (if any) has been read back.
  Future<void> get restored => _restored.future;

  int get _now => ref.read(clockProvider).now().millisecondsSinceEpoch;

  /// Set by the watcher: whether the goal alert is scheduled now, so the
  /// app does not sound it a second time (as the rest timer, TIMER-6).
  bool goalAlertPending = false;

  @override
  Hold? build() {
    ref.onDispose(() => _soundTimer?.cancel());
    unawaited(_restore());
    return null;
  }

  Future<void> _restore() async {
    try {
      final stored = Hold.tryParse(
        await ref.read(installStateRepositoryProvider).runningHold(),
      );
      // A hold started meanwhile wins over the stored one.
      if (stored != null && state == null) _set(stored, persist: false);
    } finally {
      _restored.complete();
    }
  }

  /// The play button (TIME-5): starts the 3 second lead-in to a hold
  /// (TIME-15) and cancels a running rest timer (TIME-11). Never over
  /// another hold.
  ///
  /// The very first one asks for the notification permission before the
  /// countdown, which starts after the answer (A155; asked once, as when
  /// the first rest timer starts, TIMER-7). Completes once the hold is on.
  Future<void> start({
    required String exerciseId,
    required int goalSeconds,
    required int setNumber,
    double? weightKg,
    int? lastSetSeconds,
    ZonedInstant? performedAt,
    int? restSeconds,
  }) async {
    if (state != null || _asking) return;
    if (!ref.read(timerAlertStatusProvider).asked) {
      _asking = true;
      try {
        await ref.read(timerAlertStatusProvider.notifier).askOnce();
      } finally {
        _asking = false;
      }
      if (!ref.mounted || state != null) return;
    }
    ref.read(restTimerProvider.notifier).reset();
    _set(
      Hold(
        exerciseId: exerciseId,
        // TIME-20: the real start is the end of the countdown.
        startedAtMillis: _now + HoldRules.leadInSeconds * 1000,
        goalSeconds: goalSeconds,
        setNumber: setNumber,
        weightKg: weightKg,
        lastSetSeconds: lastSetSeconds,
        performedAt: performedAt,
        restSeconds: restSeconds,
      ),
    );
    // "3" (TIME-17); the timer plays the others. Straight from the tap, so
    // not through [_play]: right after the permission question Android may
    // not count the app as in front yet.
    unawaited(ref.read(alertSoundProvider).beep());
  }

  /// The permission question is open.
  var _asking = false;

  /// Start now (TIME-16): skips the rest of the lead-in.
  void startNow() {
    final hold = state;
    if (hold == null || !hold.isLeadIn(_now)) return;
    _set(hold.startNow(_now));
    unawaited(ref.read(alertSoundProvider).startBeep());
  }

  /// Stop (TIME-8): the time freezes and the result view shows. Before
  /// the real start every stop is a Cancel (TIME-18, A156): nothing was
  /// held, so there is no result.
  void stop() {
    final hold = state;
    if (hold == null || !hold.isRunning) return;
    _set(hold.isLeadIn(_now) ? null : hold.stop(_now));
  }

  /// The Weight card changed on the Log while the hold runs (TIME-10).
  void setWeight(String exerciseId, double kg) {
    final hold = state;
    if (hold == null || hold.exerciseId != exerciseId) return;
    if (hold.weightKg == null || hold.weightKg == kg) return;
    _set(hold.withWeight(kg));
  }

  /// Discard (TIME-8) and Cancel (TIME-18): drops the hold, nothing is
  /// saved.
  void discard() => _set(null);

  /// Before Finish exercise or Finish superset of [exerciseIds], or the end
  /// of a run with them (A189):
  /// their hold still in its lead-in is a Cancel, nothing was held. False
  /// when it has time on it: that is to be added or discarded first, on
  /// the stopwatch.
  bool releaseForFinish(Iterable<String> exerciseIds) {
    final hold = state;
    if (hold == null || !exerciseIds.contains(hold.exerciseId)) return true;
    if (!hold.isRunning || !hold.isLeadIn(_now)) return false;
    discard();
    return true;
  }

  /// The app is in front again: the phone may have slept, and Dart's
  /// timers stand still meanwhile, so the next sound is timed anew.
  void onResumed() => _scheduleSound();

  /// Add (TIME-10): saves exactly [seconds] as a time set (with the
  /// weight for a weighted exercise) to the exercise's draft, makes the
  /// goal the Time card's next value (TIME-4), ends the hold and starts
  /// the rest timer as Add set does (TIMER-1', TIMER-1 (sprint 7)).
  Future<void> add(int seconds) async {
    final hold = state;
    if (hold == null || seconds < 1) return;
    final id = hold.exerciseId;
    // Read everything before the first await: the screen may go.
    final entries = ref.read(entryRepositoryProvider);
    final exercises = ref.read(exerciseRepositoryProvider);
    final autoStart = ref.read(currentSettingsProvider).autoStartRestTimer;
    // SSET-6: in a superset the hold says which rest to start.
    final int rest =
        hold.restSeconds ?? ref.read(exerciseRestSecondsProvider(id));
    final timer = ref.read(restTimerProvider.notifier);
    final now = ZonedInstant.fromDateTime(ref.read(clockProvider).now());
    _set(null);
    final exercise = await exercises.byId(id);
    if (exercise != null && exercise.timeGoalSeconds != hold.goalSeconds) {
      await exercises.setTimeGoal(id, hold.goalSeconds);
    }
    final draft = await entries.draftFor(id);
    await entries.addDraftSet(
      exerciseId: id,
      set: SetData.timed(durationSeconds: seconds, weightKg: hold.weightKg),
      performedAt: draft?.entry.performedAt ?? hold.performedAt ?? now,
    );
    if (autoStart) timer.afterSet(restSeconds: rest, exerciseId: id);
  }

  void _set(Hold? next, {bool persist = true}) {
    state = next;
    if (persist) {
      unawaited(
        ref.read(installStateRepositoryProvider).setRunningHold(next?.encode()),
      );
    }
    _scheduleSound();
  }

  /// One timer to the next sound (TIME-7, TIME-17); nothing ticks in
  /// between. In the background the scheduled notification makes the goal
  /// sound and the beeps are not played (nothing runs there).
  void _scheduleSound() {
    _soundTimer?.cancel();
    final hold = state;
    if (hold == null) return;
    final next = HoldRules.nextSound(hold, _now);
    if (next == null) return;
    _soundTimer = Timer(Duration(milliseconds: next.atMillis - _now), () {
      if (state != hold) return; // stopped or changed meanwhile
      _play(next.sound);
      _scheduleSound();
    });
  }

  void _play(HoldSound next) {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final foreground =
        lifecycle == null || lifecycle == AppLifecycleState.resumed;
    final sound = ref.read(alertSoundProvider);
    switch (next) {
      case HoldSound.beep:
        if (foreground) unawaited(sound.beep());
      case HoldSound.start:
        if (foreground) unawaited(sound.startBeep());
      case HoldSound.goal:
        if (!goalAlertPending) unawaited(sound.play());
    }
  }
}
