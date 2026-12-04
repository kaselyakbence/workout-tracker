import 'dart:convert';

import '../core/time.dart';
import 'timer_alerts.dart';

/// A hold on the stopwatch (TIME-6 to TIME-13 (sprint 8)): one at a time,
/// for the whole app.
///
/// Time is never counted: a hold stores its start (and its stop) as
/// instants from the injected Clock, and the time held is derived from
/// "now" (TIME-13). So it survives the screen locking, the app going to
/// the background and (stored, A97) the app being killed.
final class Hold {
  const Hold({
    required this.exerciseId,
    required this.startedAtMillis,
    required this.goalSeconds,
    required this.setNumber,
    this.weightKg,
    this.lastSetSeconds,
    this.performedAt,
    this.stoppedAtMillis,
    this.restSeconds,
  });

  final String exerciseId;
  final int startedAtMillis;

  /// The Time card's value when the hold started; 0 = no target (TIME-9).
  final int goalSeconds;

  /// "Set 4": the set the hold will add.
  final int setNumber;

  /// The Weight card's value (kg) for an exercise that uses a weight, kept
  /// in step with the card while the hold runs (TIME-10); null otherwise.
  final double? weightKg;

  /// "Last set 0:50": the time of the set before, if any.
  final int? lastSetSeconds;

  /// The session time picked on the Log before its first set (LOG-11), so
  /// the set added from the stopwatch lands on it; null = now.
  final ZonedInstant? performedAt;

  /// When Stop was tapped; null while it runs.
  final int? stoppedAtMillis;

  /// The rest Add starts in a superset (SSET-6): 0 for a member that is
  /// not the round's last, the group's longest rest for the last; null =
  /// the exercise's own rest, as outside a superset.
  final int? restSeconds;

  bool get isRunning => stoppedAtMillis == null;

  bool get hasGoal => goalSeconds > 0;

  /// The instant the goal is reached, or null without a goal.
  int? get goalAtMillis =>
      hasGoal ? startedAtMillis + goalSeconds * 1000 : null;

  /// Whole seconds held: up to now while it runs, up to the stop after.
  int elapsedSeconds(int nowMillis) {
    final ms = (stoppedAtMillis ?? nowMillis) - startedAtMillis;
    return ms <= 0 ? 0 : ms ~/ 1000;
  }

  /// Stop (TIME-8); a stopped hold keeps its first stop.
  Hold stop(int nowMillis) =>
      isRunning ? _copy(stoppedAtMillis: nowMillis) : this;

  Hold withWeight(double? kg) => _copy(weightKg: kg, keepWeight: false);

  Hold _copy({
    double? weightKg,
    bool keepWeight = true,
    int? stoppedAtMillis,
  }) => Hold(
    exerciseId: exerciseId,
    startedAtMillis: startedAtMillis,
    goalSeconds: goalSeconds,
    setNumber: setNumber,
    weightKg: keepWeight ? this.weightKg : weightKg,
    lastSetSeconds: lastSetSeconds,
    performedAt: performedAt,
    stoppedAtMillis: stoppedAtMillis ?? this.stoppedAtMillis,
    restSeconds: restSeconds,
  );

  Map<String, Object?> toJson() => {
    'exerciseId': exerciseId,
    'startedAt': startedAtMillis,
    'goal': goalSeconds,
    'set': setNumber,
    if (weightKg != null) 'weightKg': weightKg,
    if (lastSetSeconds != null) 'lastSet': lastSetSeconds,
    if (performedAt case final p?) 'performedAt': p.utcMillis,
    if (performedAt case final p?) 'offset': p.offsetMinutes,
    if (stoppedAtMillis != null) 'stoppedAt': stoppedAtMillis,
    if (restSeconds != null) 'rest': restSeconds,
  };

  /// Throws on a malformed map; [tryParse] is the forgiving entry point.
  factory Hold.fromJson(Map<String, Object?> json) {
    final performed = json['performedAt'] as int?;
    return Hold(
      exerciseId: json['exerciseId']! as String,
      startedAtMillis: json['startedAt']! as int,
      goalSeconds: json['goal']! as int,
      setNumber: json['set']! as int,
      weightKg: (json['weightKg'] as num?)?.toDouble(),
      lastSetSeconds: json['lastSet'] as int?,
      performedAt: performed == null
          ? null
          : ZonedInstant(performed, json['offset']! as int),
      stoppedAtMillis: json['stoppedAt'] as int?,
      restSeconds: json['rest'] as int?,
    );
  }

  String encode() => jsonEncode(toJson());

  /// The stored hold (TIME-13); anything unreadable is no hold.
  static Hold? tryParse(String? stored) {
    if (stored == null || stored.isEmpty) return null;
    try {
      return Hold.fromJson((jsonDecode(stored) as Map).cast<String, Object?>());
    } on Object {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Hold &&
      other.exerciseId == exerciseId &&
      other.startedAtMillis == startedAtMillis &&
      other.goalSeconds == goalSeconds &&
      other.setNumber == setNumber &&
      other.weightKg == weightKg &&
      other.lastSetSeconds == lastSetSeconds &&
      other.performedAt == performedAt &&
      other.stoppedAtMillis == stoppedAtMillis &&
      other.restSeconds == restSeconds;

  @override
  int get hashCode => Object.hash(
    exerciseId,
    startedAtMillis,
    goalSeconds,
    setNumber,
    weightKg,
    lastSetSeconds,
    performedAt,
    stoppedAtMillis,
    restSeconds,
  );

  @override
  String toString() => 'Hold(${encode()})';
}

/// The two arcs of the ring, each 0..1 of a lap.
typedef HoldRing = ({double progress, double overtime});

enum HoldSound {
  /// One of the three short beeps before the goal.
  beep,

  /// The goal: the rest timer's alert sound.
  goal,
}

enum HoldChoiceKind {
  /// "your goal"
  goal,

  /// "what you held"
  held,
}

/// One Add button of the result view: exactly the number it saves.
final class HoldChoice {
  const HoldChoice(this.seconds, this.kind);

  final int seconds;
  final HoldChoiceKind kind;

  @override
  bool operator ==(Object other) =>
      other is HoldChoice && other.seconds == seconds && other.kind == kind;

  @override
  int get hashCode => Object.hash(seconds, kind);

  @override
  String toString() => 'HoldChoice($seconds, $kind)';
}

/// The line under the time held: "+0:02", "0:32 short" or no target.
final class HoldLine {
  const HoldLine.over(int seconds) : this._(seconds, false);
  const HoldLine.short(int seconds) : this._(seconds, true);
  const HoldLine.noTarget() : this._(null, false);
  const HoldLine._(this.seconds, this.isShort);

  /// Past (or short of) the goal; null without a goal.
  final int? seconds;
  final bool isShort;

  @override
  bool operator ==(Object other) =>
      other is HoldLine && other.seconds == seconds && other.isShort == isShort;

  @override
  int get hashCode => Object.hash(seconds, isShort);

  @override
  String toString() => 'HoldLine($seconds, short: $isShort)';
}

/// The result view (TIME-8, TIME-9): the choices, the filled one first.
typedef HoldResult = ({HoldLine line, List<HoldChoice> choices});

abstract final class HoldRules {
  /// The beeps come in the last [beepSeconds] before the goal (TIME-7).
  static const beepSeconds = 3;

  /// A goal-less ring is one minute that restarts (TIME-9).
  static const openLapSeconds = 60;

  /// How far past the goal it still suggests the goal (TIME-8): 2 s for a
  /// goal under 30 s, 3 s from 30 s to 60 s, 5 s over 60 s.
  static int nearThreshold(int goalSeconds) => goalSeconds < 30
      ? 2
      : goalSeconds <= 60
      ? 3
      : 5;

  /// The ring for [elapsed] seconds: it fills clockwise to the goal, then
  /// a second arc counts the overtime, one goal per lap (board 140). A
  /// whole extra lap reads full, not empty.
  ///
  /// [elapsed] may be fractional: the ring glides between seconds.
  static HoldRing ring(num elapsed, int goalSeconds) {
    if (goalSeconds <= 0) {
      return (
        progress: (elapsed % openLapSeconds) / openLapSeconds,
        overtime: 0,
      );
    }
    if (elapsed <= goalSeconds) {
      return (progress: elapsed / goalSeconds, overtime: 0);
    }
    final over = (elapsed - goalSeconds) % goalSeconds;
    return (progress: 1, overtime: over == 0 ? 1 : over / goalSeconds);
  }

  /// The next sound after [nowMillis]: a beep at each of the last three
  /// whole seconds before the goal (from the first second on), the goal
  /// sound at the goal; none without a goal, once past it or stopped.
  static ({int atMillis, HoldSound sound})? nextSound(
    Hold hold,
    int nowMillis,
  ) {
    if (!hold.isRunning || !hold.hasGoal) return null;
    final goal = hold.goalSeconds;
    for (var s = goal - beepSeconds; s <= goal; s++) {
      if (s < 1) continue;
      final at = hold.startedAtMillis + s * 1000;
      if (at > nowMillis) {
        return (
          atMillis: at,
          sound: s == goal ? HoldSound.goal : HoldSound.beep,
        );
      }
    }
    return null;
  }

  /// Milliseconds to the hold's next whole second: when the shown time
  /// changes.
  static int nextTickMillis(Hold hold, int nowMillis) {
    final ms = nowMillis - hold.startedAtMillis;
    if (ms < 0) return -ms;
    return 1000 - ms % 1000;
  }

  /// What the result view offers for [held] seconds against [goalSeconds]
  /// (TIME-8, TIME-9). The filled choice comes first; each saves exactly
  /// its own number. Nothing held, nothing to add (only Discard).
  static HoldResult result(int held, int goalSeconds) {
    if (goalSeconds <= 0) {
      return (
        line: const HoldLine.noTarget(),
        choices: [if (held > 0) HoldChoice(held, HoldChoiceKind.held)],
      );
    }
    if (held < goalSeconds) {
      return (
        line: HoldLine.short(goalSeconds - held),
        choices: [if (held > 0) HoldChoice(held, HoldChoiceKind.held)],
      );
    }
    final over = held - goalSeconds;
    const goal = HoldChoiceKind.goal;
    if (over == 0) {
      return (line: const HoldLine.over(0), choices: [HoldChoice(held, goal)]);
    }
    final toGoal = HoldChoice(goalSeconds, goal);
    final toHeld = HoldChoice(held, HoldChoiceKind.held);
    return (
      line: HoldLine.over(over),
      choices: over <= nearThreshold(goalSeconds)
          ? [toGoal, toHeld]
          : [toHeld, toGoal],
    );
  }
}

/// The hold's notifications (TIME-12), decided like the rest timer's
/// (`TimerAlerts`): the goal alert is scheduled only while the app is in
/// the background (in the foreground the app plays the sound, so it is
/// never heard twice), and once the goal is reached it stays until Stop,
/// Add or Discard. The ongoing one shows while the hold runs.
abstract final class HoldAlerts {
  static TimerAlertAction decide({
    required Hold? hold,
    required int nowMillis,
    required bool inForeground,
    required bool notificationsAllowed,
    required bool exactAllowed,
  }) {
    final goalAt = hold?.goalAtMillis;
    if (hold == null ||
        !hold.isRunning ||
        goalAt == null ||
        !notificationsAllowed) {
      return const CancelAlert();
    }
    if (nowMillis >= goalAt) return const KeepAlert();
    if (inForeground) return const CancelAlert();
    return ScheduleAlert(goalAt, exact: exactAllowed);
  }

  /// The start the ongoing notification's chronometer counts from, or
  /// null to hide it.
  static int? ongoing({
    required Hold? hold,
    required bool notificationsAllowed,
  }) => notificationsAllowed && hold != null && hold.isRunning
      ? hold.startedAtMillis
      : null;
}
