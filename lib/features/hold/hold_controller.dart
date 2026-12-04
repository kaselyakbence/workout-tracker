import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/services/alert_sound.dart';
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

  /// The play button (TIME-5): starts a hold and cancels a running rest
  /// timer (TIME-11). Never over another hold.
  void start({
    required String exerciseId,
    required int goalSeconds,
    required int setNumber,
    double? weightKg,
    int? lastSetSeconds,
    ZonedInstant? performedAt,
    int? restSeconds,
  }) {
    if (state != null) return;
    ref.read(restTimerProvider.notifier).reset();
    _set(
      Hold(
        exerciseId: exerciseId,
        startedAtMillis: _now,
        goalSeconds: goalSeconds,
        setNumber: setNumber,
        weightKg: weightKg,
        lastSetSeconds: lastSetSeconds,
        performedAt: performedAt,
        restSeconds: restSeconds,
      ),
    );
  }

  /// Stop (TIME-8): the time freezes and the result view shows.
  void stop() {
    final hold = state;
    if (hold == null || !hold.isRunning) return;
    _set(hold.stop(_now));
  }

  /// The Weight card changed on the Log while the hold runs (TIME-10).
  void setWeight(String exerciseId, double kg) {
    final hold = state;
    if (hold == null || hold.exerciseId != exerciseId) return;
    if (hold.weightKg == null || hold.weightKg == kg) return;
    _set(hold.withWeight(kg));
  }

  /// Discard (TIME-8): drops the hold, nothing is saved.
  void discard() => _set(null);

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

  /// One timer to the next sound (TIME-7); nothing ticks in between. In
  /// the background the scheduled notification makes the goal sound and
  /// the beeps are not played (nothing runs there).
  void _scheduleSound() {
    _soundTimer?.cancel();
    final hold = state;
    if (hold == null) return;
    final next = HoldRules.nextSound(hold, _now);
    if (next == null) return;
    _soundTimer = Timer(Duration(milliseconds: next.atMillis - _now), () {
      if (state != hold) return; // stopped or changed meanwhile
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      final foreground =
          lifecycle == null || lifecycle == AppLifecycleState.resumed;
      final sound = ref.read(alertSoundProvider);
      if (foreground && next.sound == HoldSound.beep) {
        unawaited(sound.beep());
      } else if (next.sound == HoldSound.goal && !goalAlertPending) {
        unawaited(sound.play());
      }
      _scheduleSound();
    });
  }
}
