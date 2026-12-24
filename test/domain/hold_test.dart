import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/hold.dart';
import 'package:workoutlog/domain/timer_alerts.dart';
import 'package:workoutlog/domain/validation/set_rules.dart';

/// TIME-6 to TIME-13 (sprint 8): the stopwatch's pure rules.
void main() {
  const start = 1000000;
  Hold hold({int goal = 60, int? stoppedAt, double? kg}) => Hold(
    exerciseId: 'plank',
    startedAtMillis: start,
    goalSeconds: goal,
    setNumber: 4,
    weightKg: kg,
    lastSetSeconds: 50,
    stoppedAtMillis: stoppedAt,
  );
  int at(int seconds, [int ms = 0]) => start + seconds * 1000 + ms;

  group('Hold (TIME-13: timestamps, never a counter)', () {
    test('elapsed is whole seconds from the start to now', () {
      final h = hold();
      expect(h.elapsedSeconds(start), 0);
      expect(h.elapsedSeconds(at(0, 999)), 0);
      expect(h.elapsedSeconds(at(32, 400)), 32);
      // A clock before the start (changed by the user) reads 0.
      expect(h.elapsedSeconds(start - 5000), 0);
    });

    test('stop freezes the time at the stop', () {
      final h = hold().stop(at(62, 300));
      expect(h.isRunning, isFalse);
      expect(h.elapsedSeconds(at(500)), 62);
      // Stopping again keeps the first stop.
      expect(h.stop(at(90)).stoppedAtMillis, at(62, 300));
    });

    test('the goal instant, none without a goal', () {
      expect(hold().goalAtMillis, at(60));
      expect(hold(goal: 0).goalAtMillis, isNull);
    });

    test('withWeight keeps everything else', () {
      final h = hold(kg: 10).withWeight(12.5);
      expect(h.weightKg, 12.5);
      expect(h.startedAtMillis, start);
      expect(h.setNumber, 4);
    });

    test('round-trips through JSON, with and without the optional parts', () {
      final full = Hold(
        exerciseId: 'plank',
        startedAtMillis: start,
        goalSeconds: 45,
        setNumber: 2,
        weightKg: 10,
        lastSetSeconds: 41,
        performedAt: const ZonedInstant(123456, 120),
        stoppedAtMillis: at(50),
        restSeconds: 105, // SSET-6
      );
      expect(Hold.fromJson(full.toJson()), full);
      final bare = hold(goal: 0);
      expect(Hold.fromJson(bare.toJson()), bare);
    });

    test('a broken stored value reads as no hold', () {
      expect(Hold.tryParse(null), isNull);
      expect(Hold.tryParse(''), isNull);
      expect(Hold.tryParse('{"exerciseId": 3}'), isNull);
      expect(Hold.tryParse('not json'), isNull);
      expect(Hold.tryParse(hold().encode()), hold());
    });
  });

  group('HoldRules.ring (TIME-6, TIME-9)', () {
    test('fills clockwise to the goal', () {
      expect(HoldRules.ring(32, 60).progress, closeTo(32 / 60, 1e-9));
      expect(HoldRules.ring(32, 60).overtime, 0);
      expect(HoldRules.ring(60, 60).progress, 1);
    });

    test('past the goal a second arc grows, a lap is the goal', () {
      final r = HoldRules.ring(62, 60);
      expect(r.progress, 1);
      expect(r.overtime, closeTo(2 / 60, 1e-9)); // board 140: 31.4/942.5
      // A full extra lap stays full instead of vanishing.
      expect(HoldRules.ring(120, 60).overtime, 1);
      expect(HoldRules.ring(125, 60).overtime, closeTo(5 / 60, 1e-9));
    });

    test('no goal: one minute that restarts', () {
      expect(HoldRules.ring(32, 0).progress, closeTo(32 / 60, 1e-9));
      expect(HoldRules.ring(60, 0).progress, 0);
      expect(HoldRules.ring(75, 0).progress, closeTo(15 / 60, 1e-9));
      expect(HoldRules.ring(75, 0).overtime, 0);
    });
  });

  group('HoldRules.nextSound (TIME-7)', () {
    test('a beep each second of the last 3, then the goal sound', () {
      expect(HoldRules.nextSound(hold(), at(10)), (
        atMillis: at(57),
        sound: HoldSound.beep,
      ));
      expect(HoldRules.nextSound(hold(), at(57)), (
        atMillis: at(58),
        sound: HoldSound.beep,
      ));
      expect(HoldRules.nextSound(hold(), at(59, 500)), (
        atMillis: at(60),
        sound: HoldSound.goal,
      ));
      expect(HoldRules.nextSound(hold(), at(60)), isNull);
    });

    test('short goals beep only from the first second', () {
      expect(HoldRules.nextSound(hold(goal: 2), start), (
        atMillis: at(1),
        sound: HoldSound.beep,
      ));
      expect(HoldRules.nextSound(hold(goal: 1), start), (
        atMillis: at(1),
        sound: HoldSound.goal,
      ));
    });

    test('no sound without a goal or once stopped (TIME-9)', () {
      expect(HoldRules.nextSound(hold(goal: 0), start), isNull);
      expect(HoldRules.nextSound(hold(stoppedAt: at(30)), at(30)), isNull);
    });
  });

  group('HoldRules.nearThreshold (TIME-8)', () {
    test('2 s under 30 s, 3 s from 30 to 60 s, 5 s over 60 s', () {
      expect(HoldRules.nearThreshold(29), 2);
      expect(HoldRules.nearThreshold(30), 3);
      expect(HoldRules.nearThreshold(60), 3);
      expect(HoldRules.nearThreshold(61), 5);
    });
  });

  group('HoldRules.result (TIME-8, TIME-9)', () {
    test('just past the goal: the goal is filled (board 141)', () {
      final r = HoldRules.result(62, 60);
      expect(r.line, const HoldLine.over(2));
      expect(r.choices, const [
        HoldChoice(60, HoldChoiceKind.goal),
        HoldChoice(62, HoldChoiceKind.held),
      ]);
    });

    test('well past the goal: the held time is filled (board 142)', () {
      final r = HoldRules.result(67, 60);
      expect(r.line, const HoldLine.over(7));
      expect(r.choices.first, const HoldChoice(67, HoldChoiceKind.held));
      expect(r.choices.last, const HoldChoice(60, HoldChoiceKind.goal));
    });

    test('the threshold is inclusive and follows the goal', () {
      expect(HoldRules.result(63, 60).choices.first.kind, HoldChoiceKind.goal);
      expect(HoldRules.result(64, 60).choices.first.kind, HoldChoiceKind.held);
      expect(HoldRules.result(22, 20).choices.first.kind, HoldChoiceKind.goal);
      expect(HoldRules.result(23, 20).choices.first.kind, HoldChoiceKind.held);
      expect(HoldRules.result(95, 90).choices.first.kind, HoldChoiceKind.goal);
      expect(HoldRules.result(96, 90).choices.first.kind, HoldChoiceKind.held);
    });

    test('no silent rounding: each choice is its exact number', () {
      for (final held in [61, 62, 63, 64, 70]) {
        final r = HoldRules.result(held, 60);
        expect(r.choices.map((c) => c.seconds).toSet(), {60, held});
      }
    });

    test('stopped early: only what was held (board 143)', () {
      final r = HoldRules.result(28, 60);
      expect(r.line, const HoldLine.short(32));
      expect(r.choices, const [HoldChoice(28, HoldChoiceKind.held)]);
    });

    test('exactly at the goal: one choice, the goal', () {
      final r = HoldRules.result(60, 60);
      expect(r.line, const HoldLine.over(0));
      expect(r.choices, const [HoldChoice(60, HoldChoiceKind.goal)]);
    });

    test('no goal: only what was held, no choice (board 144)', () {
      final r = HoldRules.result(41, 0);
      expect(r.line, const HoldLine.noTarget());
      expect(r.choices, const [HoldChoice(41, HoldChoiceKind.held)]);
    });

    test('nothing held: nothing to add, only Discard', () {
      expect(HoldRules.result(0, 60).choices, isEmpty);
      expect(HoldRules.result(0, 0).choices, isEmpty);
    });
  });

  group('HoldAlerts (TIME-7, TIME-12)', () {
    TimerAlertAction decide(
      Hold? h,
      int now, {
      bool foreground = false,
      bool allowed = true,
      bool exact = true,
    }) => HoldAlerts.decide(
      hold: h,
      nowMillis: now,
      inForeground: foreground,
      notificationsAllowed: allowed,
      exactAllowed: exact,
    );

    test('in the background the goal alert is scheduled at the goal', () {
      expect(decide(hold(), at(10)), ScheduleAlert(at(60), exact: true));
      expect(
        decide(hold(), at(10), exact: false),
        ScheduleAlert(at(60), exact: false),
      );
    });

    test('in the foreground the app plays the sound instead', () {
      expect(decide(hold(), at(10), foreground: true), const CancelAlert());
    });

    test('once the goal is reached the alert stays until Stop', () {
      expect(decide(hold(), at(61)), const KeepAlert());
      expect(decide(hold(), at(61), foreground: true), const KeepAlert());
      expect(decide(hold(stoppedAt: at(62)), at(63)), const CancelAlert());
    });

    test('nothing without a hold, a goal or the permission', () {
      expect(decide(null, at(10)), const CancelAlert());
      expect(decide(hold(goal: 0), at(10)), const CancelAlert());
      expect(decide(hold(), at(10), allowed: false), const CancelAlert());
    });

    test('the ongoing notification shows while the hold runs', () {
      expect(
        HoldAlerts.ongoing(
          hold: hold(),
          nowMillis: start,
          notificationsAllowed: true,
        ),
        start,
      );
      expect(
        HoldAlerts.ongoing(
          hold: hold(goal: 0),
          nowMillis: at(1),
          notificationsAllowed: true,
        ),
        start,
      );
      expect(
        HoldAlerts.ongoing(
          hold: hold(stoppedAt: at(5)),
          nowMillis: at(6),
          notificationsAllowed: true,
        ),
        isNull,
      );
      expect(
        HoldAlerts.ongoing(
          hold: hold(),
          nowMillis: at(1),
          notificationsAllowed: false,
        ),
        isNull,
      );
      expect(
        HoldAlerts.ongoing(
          hold: null,
          nowMillis: at(1),
          notificationsAllowed: true,
        ),
        isNull,
      );
    });
  });

  group('HoldRules.nextTickMillis', () {
    test('waits for the next whole second of the hold', () {
      expect(HoldRules.nextTickMillis(hold(), at(3, 200)), 800);
      expect(HoldRules.nextTickMillis(hold(), at(3)), 1000);
      expect(HoldRules.nextTickMillis(hold(), start - 300), 300);
    });
  });

  group('the lead-in (TIME-15 to TIME-20 (sprint 9))', () {
    // `start` is the end of the countdown; the tap was 3 seconds before.
    test('3, 2, 1, then the hold at 0:00', () {
      final h = hold();
      expect(h.at(at(-3)), (leadIn: 3, elapsed: 0));
      expect(h.at(at(-3, 1)), (leadIn: 3, elapsed: 0));
      expect(h.at(at(-2)), (leadIn: 2, elapsed: 0));
      expect(h.at(at(-1)), (leadIn: 1, elapsed: 0));
      expect(h.at(start - 1), (leadIn: 1, elapsed: 0));
      expect(h.at(start), (leadIn: 0, elapsed: 0));
      expect(h.at(at(32)), (leadIn: 0, elapsed: 32));
      expect(h.isLeadIn(start - 1), isTrue);
      expect(h.isLeadIn(start), isFalse);
    });

    test('a clock set back is not a countdown', () {
      expect(hold().at(at(-4)), (leadIn: 0, elapsed: 0));
      expect(hold().isLeadIn(at(-3600)), isFalse);
    });

    test('Start now moves the real start to now, and only in the lead-in', () {
      final early = hold(kg: 10).startNow(at(-2, 400));
      expect(early.startedAtMillis, at(-2, 400));
      expect(early.weightKg, 10);
      expect(early.at(at(-2, 400)), (leadIn: 0, elapsed: 0));
      expect(early.goalAtMillis, at(-2, 400) + 60000);
      expect(hold().startNow(at(5)), hold());
    });

    test('the ring drains from full to empty, then the hold fills it', () {
      expect(HoldRules.ring(-3, 60).leadIn, 1);
      expect(HoldRules.ring(-1, 60).leadIn, closeTo(1 / 3, 1e-9)); // 182
      expect(HoldRules.ring(-1, 0).leadIn, closeTo(1 / 3, 1e-9));
      expect(HoldRules.ring(-1, 60).progress, 0);
      expect(HoldRules.ring(0, 60), (leadIn: 0, progress: 0, overtime: 0));
      expect(HoldRules.ring(32, 60).leadIn, 0);
    });

    test('beeps at 2 and 1, the longer one at the start, goal or not', () {
      for (final goal in [60, 0]) {
        final h = hold(goal: goal);
        expect(HoldRules.nextSound(h, at(-3)), (
          atMillis: at(-2),
          sound: HoldSound.beep,
        ));
        expect(HoldRules.nextSound(h, at(-2)), (
          atMillis: at(-1),
          sound: HoldSound.beep,
        ));
        expect(HoldRules.nextSound(h, at(-1)), (
          atMillis: start,
          sound: HoldSound.start,
        ));
      }
      expect(HoldRules.nextSound(hold(), start)?.atMillis, at(57));
    });

    test('the number changes on each whole second of the countdown', () {
      expect(HoldRules.nextTickMillis(hold(), at(-3)), 1000);
      expect(HoldRules.nextTickMillis(hold(), at(-2, 250)), 750);
      expect(HoldRules.nextTickMillis(hold(), start - 300), 300);
    });

    test('the ongoing notification appears at the real start', () {
      int? ongoing(int now) => HoldAlerts.ongoing(
        hold: hold(),
        nowMillis: now,
        notificationsAllowed: true,
      );
      expect(ongoing(at(-3)), isNull);
      expect(ongoing(start - 1), isNull);
      expect(ongoing(start), start);
    });

    test('left during the countdown, the goal alert counts from the start', () {
      expect(
        HoldAlerts.decide(
          hold: hold(),
          nowMillis: at(-2),
          inForeground: false,
          notificationsAllowed: true,
          exactAllowed: true,
        ),
        ScheduleAlert(at(60), exact: true),
      );
    });
  });

  test('a hold longer than a set can store offers the longest set', () {
    const max = SetRules.maxDurationSeconds;
    const longest = HoldChoice(max, HoldChoiceKind.longest);
    expect(HoldRules.result(max, 0).choices, const [
      HoldChoice(max, HoldChoiceKind.held),
    ]);
    expect(HoldRules.result(max + 1, 0).choices, const [longest]);
    final r = HoldRules.result(max + 100, 60);
    expect(r.line, const HoldLine.over(max + 40));
    expect(r.choices, const [longest, HoldChoice(60, HoldChoiceKind.goal)]);
    // The goal is the longest set itself: one button.
    expect(HoldRules.result(max + 9, max).choices, const [
      HoldChoice(max, HoldChoiceKind.goal),
    ]);
  });
}
