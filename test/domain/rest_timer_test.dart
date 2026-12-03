import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/rest_timer.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';

const s = 1000;

void main() {
  const idle = RestTimerState.idle();
  const rest = 105; // the open exercise's rest time (TIMER-10)

  group('RestTimerState (TIMER-1\', 2, 3\', 4\', 5, 9, 10)', () {
    test('idle shows the open exercise\'s rest time (TIMER-10)', () {
      expect(idle.status, RestTimerStatus.idle);
      expect(idle.displaySeconds(0, restSeconds: rest), 105);
      expect(idle.displaySeconds(0, restSeconds: 120), 120);
      expect(idle.isTicking(0), isFalse);
      expect(idle.isIdle(0), isTrue);
    });

    test('remaining time is derived from endsAt, not ticked', () {
      final t = idle.start(1000 * s, restSeconds: rest);
      expect(t.endsAtMillis, 1105 * s);
      expect(t.displaySeconds(1000 * s, restSeconds: 60), 105);
      expect(t.displaySeconds(1050 * s, restSeconds: 60), 55);
      expect(t.displaySeconds(1104 * s + 1, restSeconds: 60), 1); // rounds up
      expect(t.isTicking(1104 * s), isTrue);
    });

    group('reaching zero returns to idle (TIMER-9)', () {
      final run = idle.start(0, restSeconds: rest);

      test('a run past its end reads as idle, showing the rest time', () {
        expect(run.isTicking(105 * s), isFalse);
        expect(run.isIdle(105 * s), isTrue);
        // Never 00:00: the bar shows the rest time again (N2, N11).
        expect(run.displaySeconds(105 * s, restSeconds: 120), 120);
        expect(run.displaySeconds(999 * s, restSeconds: 90), 90);
      });

      test('settle records that it completed (not reset)', () {
        final done = run.settle(105 * s);
        expect(done.status, RestTimerStatus.idle);
        expect(done.completedAtMillis, 105 * s);
        expect(done.completed, isTrue);
        expect(run.settle(50 * s), same(run)); // still running
        expect(idle.settle(0), same(idle));
      });

      test('play after it ended starts a fresh run', () {
        final again = run.start(200 * s, restSeconds: 60);
        expect(again.isTicking(200 * s), isTrue);
        expect(again.endsAtMillis, 260 * s);
        expect(again.completedAtMillis, isNull);
      });

      test('pause after it ended does nothing', () {
        expect(run.pause(200 * s).isIdle(200 * s), isTrue);
      });
    });

    test('pause keeps the remaining time; play resumes it', () {
      final paused = idle.start(0, restSeconds: rest).pause(40 * s);
      expect(paused.status, RestTimerStatus.paused);
      expect(paused.displaySeconds(500 * s, restSeconds: 30), 65);
      expect(paused.isIdle(500 * s), isFalse);
      final resumed = paused.start(500 * s, restSeconds: 30);
      expect(resumed.endsAtMillis, 565 * s);
    });

    test('pausing an idle timer does nothing', () {
      expect(identical(idle.pause(0), idle), isTrue);
    });

    test('restart (Add set) always begins a full run (TIMER-1\')', () {
      final t = idle
          .start(0, restSeconds: rest)
          .restart(30 * s, restSeconds: 60);
      expect(t.endsAtMillis, 90 * s);
      final fromPaused = idle
          .start(0, restSeconds: rest)
          .pause(10 * s)
          .restart(50 * s, restSeconds: rest);
      expect(fromPaused.status, RestTimerStatus.running);
      expect(fromPaused.endsAtMillis, 155 * s);
    });

    group('adjust ±15 s while running is one-off (TIMER-3\')', () {
      test('running changes only the remaining time', () {
        final t = idle.start(0, restSeconds: rest).adjust(1, 10 * s);
        expect(t.displaySeconds(10 * s, restSeconds: rest), 110);
      });

      test('paused changes the paused remaining time', () {
        final t = idle
            .start(0, restSeconds: rest)
            .pause(5 * s)
            .adjust(-1, 99 * s);
        expect(t.displaySeconds(0, restSeconds: rest), 85);
      });

      test('minus near the end never adds time', () {
        final t = idle.start(0, restSeconds: rest); // 10 s left at 95 s
        expect(t.adjust(-1, 95 * s).displaySeconds(95 * s, restSeconds: 1), 10);
        expect(t.adjust(-1, 80 * s).displaySeconds(80 * s, restSeconds: 1), 15);
      });

      test('idle: the timer itself is unchanged (the rest time is stepped '
          'by RestTimerLimits.adjust and saved for the exercise)', () {
        expect(identical(idle.adjust(1, 0), idle), isTrue);
        final ended = idle.start(0, restSeconds: rest);
        expect(ended.adjust(1, 500 * s).isIdle(500 * s), isTrue);
      });
    });

    test('reset stops the timer and forgets a completion (TIMER-4\')', () {
      final t = idle.start(0, restSeconds: rest).reset();
      expect(t.status, RestTimerStatus.idle);
      expect(t.completed, isFalse);
      expect(
        idle.start(0, restSeconds: rest).settle(200 * s).reset().completed,
        isFalse,
      );
    });
  });

  // N52: a new set leaves a running or paused timer alone; it starts only
  // at zero or idle, whatever the rest time passed.
  group('afterSet: TIMER-1 (sprint 7), FIX-52', () {
    test('idle: starts a run of the rest time', () {
      final t = idle.afterSet(1000 * s, restSeconds: rest);
      expect(t.status, RestTimerStatus.running);
      expect(t.endsAtMillis, 1105 * s);
    });

    test('running: unchanged, even with another rest time', () {
      final run = idle.start(0, restSeconds: rest);
      expect(identical(run.afterSet(40 * s, restSeconds: rest), run), isTrue);
      expect(identical(run.afterSet(40 * s, restSeconds: 60), run), isTrue);
      expect(run.afterSet(40 * s, restSeconds: 60).endsAtMillis, 105 * s);
    });

    test('paused with time left: unchanged (keeps its remaining time)', () {
      final paused = idle.start(0, restSeconds: rest).pause(30 * s);
      final t = paused.afterSet(500 * s, restSeconds: 60);
      expect(identical(t, paused), isTrue);
      expect(t.status, RestTimerStatus.paused);
      expect(t.pausedRemainingMs, 75 * s);
    });

    test('at zero (a run past its end): starts again', () {
      final run = idle.start(0, restSeconds: rest);
      final t = run.afterSet(rest * s, restSeconds: 60);
      expect(t.status, RestTimerStatus.running);
      expect(t.endsAtMillis, (rest + 60) * s);
      final later = run.afterSet(300 * s, restSeconds: rest);
      expect(later.endsAtMillis, (300 + rest) * s);
    });

    test('after zero settled to idle (completed): starts again', () {
      final done = idle.start(0, restSeconds: rest).settle(200 * s);
      expect(done.completed, isTrue);
      expect(
        done.afterSet(210 * s, restSeconds: rest).isTicking(210 * s),
        true,
      );
    });

    test('after Reset: starts again', () {
      final reset = idle.start(0, restSeconds: rest).reset();
      expect(reset.afterSet(10 * s, restSeconds: rest).endsAtMillis, 115 * s);
    });
  });

  group('RestTimerLimits.adjust (idle −/+, TIMER-3\', EX-14)', () {
    test('steps by 15 s', () {
      expect(RestTimerLimits.adjust(105, 1), 120);
      expect(RestTimerLimits.adjust(105, -1), 90);
      expect(RestTimerLimits.adjust(105, -2), 75);
    });

    test('limits are 0:15 and 10:00', () {
      expect(RestTimerLimits.adjust(15, -1), 15);
      expect(RestTimerLimits.adjust(600, 1), 600);
      expect(RestTimerLimits.adjust(30, -5), 15);
    });

    // Sprint 8 (POP-4, Q90 (a)): a typed rest time is kept exactly, so
    // −/+ start from values off the grid, from 0:00 and above 10:00.
    test('off-grid values step to the next grid point, not past it', () {
      expect(RestTimerLimits.adjust(67, 1), 75);
      expect(RestTimerLimits.adjust(67, -1), 60);
      expect(RestTimerLimits.adjust(67, 2), 90);
      expect(RestTimerLimits.adjust(100, 0), 100);
    });

    test('0:00 (no rest): plus goes to 0:15, minus stays', () {
      expect(RestTimerLimits.adjust(0, 1), 15);
      expect(RestTimerLimits.adjust(0, -1), 0);
      expect(RestTimerLimits.adjust(5, 1), 15);
      expect(RestTimerLimits.adjust(5, -1), 5);
    });

    test('above 10:00 (typed): plus stays, minus comes back to 10:00', () {
      expect(RestTimerLimits.adjust(1800, 1), 1800);
      expect(RestTimerLimits.adjust(1800, -1), 600);
      expect(RestTimerLimits.adjust(607, -1), 600);
    });
  });

  group('RestTimerLimits for an exercise (POP-2, POP-4, Q90 (a))', () {
    test('0:00 to 59:59, any second', () {
      expect(RestTimerLimits.isExerciseRest(0), isTrue);
      expect(RestTimerLimits.isExerciseRest(67), isTrue);
      expect(RestTimerLimits.isExerciseRest(3599), isTrue);
      expect(RestTimerLimits.isExerciseRest(3600), isFalse);
      expect(RestTimerLimits.isExerciseRest(-1), isFalse);
    });
  });

  group('a typed rest time on the timer (POP-4)', () {
    test('a run starts with the exact rest time, not snapped', () {
      final t = idle.start(0, restSeconds: 67);
      expect(t.endsAtMillis, 67 * s);
      expect(idle.start(0, restSeconds: 1800).endsAtMillis, 1800 * s);
    });

    test('0:00 means no rest: play, restart and Add set stay idle', () {
      expect(idle.start(0, restSeconds: 0).status, RestTimerStatus.idle);
      expect(idle.restart(0, restSeconds: 0).status, RestTimerStatus.idle);
      expect(idle.afterSet(0, restSeconds: 0).status, RestTimerStatus.idle);
      expect(idle.displaySeconds(0, restSeconds: 0), 0);
    });

    test('setRemaining on a running timer sets the time left now', () {
      final run = idle.start(0, restSeconds: rest);
      final t = run.setRemaining(45, 30 * s);
      expect(t.status, RestTimerStatus.running);
      expect(t.endsAtMillis, 75 * s);
      expect(t.displaySeconds(30 * s, restSeconds: rest), 45);
    });

    test('setRemaining above 10:00 is kept (typed, up to 59:59)', () {
      final t = idle.start(0, restSeconds: rest).setRemaining(1800, 10 * s);
      expect(t.displaySeconds(10 * s, restSeconds: rest), 1800);
    });

    test('setRemaining on a paused timer keeps it paused', () {
      final paused = idle.start(0, restSeconds: rest).pause(30 * s);
      final t = paused.setRemaining(20, 500 * s);
      expect(t.status, RestTimerStatus.paused);
      expect(t.pausedRemainingMs, 20 * s);
    });

    test('setRemaining 0:00 stops the timer (no rest)', () {
      final t = idle.start(0, restSeconds: rest).setRemaining(0, 10 * s);
      expect(t.status, RestTimerStatus.idle);
      expect(t.completed, isFalse);
    });

    test('setRemaining on an idle timer (or one at zero) is unchanged', () {
      expect(identical(idle.setRemaining(45, 0), idle), isTrue);
      final ended = idle.start(0, restSeconds: rest);
      expect(ended.setRemaining(45, 500 * s).isIdle(500 * s), isTrue);
    });
  });
}
