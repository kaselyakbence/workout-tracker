import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/rest_timer.dart';

const s = 1000;

void main() {
  final idle = RestTimerState.idle(105);

  group('RestTimerState (TIMER-1..5)', () {
    test('idle shows the default duration', () {
      expect(idle.status, RestTimerStatus.idle);
      expect(idle.displaySeconds(0), 105);
      expect(idle.isTicking(0), isFalse);
    });

    test('remaining time is derived from endsAt, not ticked', () {
      final t = idle.start(1000 * s);
      expect(t.endsAtMillis, 1105 * s);
      expect(t.displaySeconds(1000 * s), 105);
      expect(t.displaySeconds(1050 * s), 55);
      expect(t.displaySeconds(1104 * s + 1), 1); // rounds up
      expect(t.isDone(1105 * s), isTrue);
      expect(t.displaySeconds(2000 * s), 0); // never negative
      expect(t.isTicking(1105 * s), isFalse);
    });

    test('pause keeps the remaining time; play resumes it', () {
      final paused = idle.start(0).pause(40 * s);
      expect(paused.status, RestTimerStatus.paused);
      expect(paused.displaySeconds(500 * s), 65);
      final resumed = paused.start(500 * s);
      expect(resumed.endsAtMillis, 565 * s);
    });

    test('pausing an idle or finished timer does nothing', () {
      expect(identical(idle.pause(0), idle), isTrue);
      final done = idle.start(0);
      expect(done.pause(200 * s).status, RestTimerStatus.running);
    });

    test('restart (Add set) always begins a full run (TIMER-1)', () {
      final t = idle.start(0).restart(30 * s);
      expect(t.endsAtMillis, 135 * s);
      final fromPaused = idle.start(0).pause(10 * s).restart(50 * s);
      expect(fromPaused.status, RestTimerStatus.running);
      expect(fromPaused.endsAtMillis, 155 * s);
    });

    group('adjust ±15 s (TIMER-3)', () {
      test('idle changes the next duration and marks it customized', () {
        final t = idle.adjust(1, 0);
        expect(t.durationMs, 120 * s);
        expect(t.customized, isTrue);
        expect(t.adjust(-2, 0).durationMs, 90 * s);
      });

      test('running changes the remaining time, not the duration', () {
        final t = idle.start(0).adjust(1, 10 * s);
        expect(t.displaySeconds(10 * s), 110);
        expect(t.durationMs, 105 * s);
      });

      test('paused changes the paused remaining time', () {
        final t = idle.start(0).pause(5 * s).adjust(-1, 99 * s);
        expect(t.displaySeconds(0), 85);
      });

      test('limits are 0:15 and 10:00', () {
        expect(RestTimerState.idle(15).adjust(-1, 0).durationMs, 15 * s);
        expect(RestTimerState.idle(600).adjust(1, 0).durationMs, 600 * s);
        expect(RestTimerState.idle(30).adjust(-5, 0).durationMs, 15 * s);
      });

      test('minus near the end never adds time', () {
        final t = idle.start(0); // 10 s left at 95 s
        expect(t.adjust(-1, 95 * s).displaySeconds(95 * s), 10);
        expect(t.adjust(-1, 80 * s).displaySeconds(80 * s), 15);
      });

      test('adjusting a finished timer sets the next duration', () {
        final done = idle.start(0);
        final t = done.adjust(1, 500 * s);
        expect(t.status, RestTimerStatus.idle);
        expect(t.durationMs, 120 * s);
      });
    });

    test('reset stops and restores the Settings default (TIMER-4)', () {
      final t = idle.adjust(3, 0).start(0).reset(90);
      expect(t.status, RestTimerStatus.idle);
      expect(t.durationMs, 90 * s);
      expect(t.customized, isFalse);
    });

    test('a new Settings default applies only while idle and untouched', () {
      expect(idle.withDefault(60).durationMs, 60 * s);
      expect(idle.adjust(1, 0).withDefault(60).durationMs, 120 * s);
      final running = idle.start(0);
      expect(identical(running.withDefault(60), running), isTrue);
    });

    test('defaults are normalized to the 15 s grid', () {
      expect(RestTimerState.idle(100).durationMs, 105 * s);
      expect(RestTimerState.idle(5).durationMs, 15 * s);
    });
  });
}
