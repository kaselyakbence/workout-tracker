import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/rest_timer.dart';
import 'package:workoutlog/domain/timer_alerts.dart';

void main() {
  const t0 = 1000000;
  final running = const RestTimerState.idle().start(
    t0,
    restSeconds: 105,
  ); // ends t0 + 105 s
  const end = t0 + 105000;

  TimerAlertAction decide(
    RestTimerState s, {
    int now = t0 + 1000,
    bool foreground = false,
    bool notifications = true,
    bool exact = true,
  }) => TimerAlerts.decide(
    state: s,
    nowMillis: now,
    inForeground: foreground,
    notificationsAllowed: notifications,
    exactAllowed: exact,
  );

  group('decide (TIMER-6)', () {
    test('backgrounded and ticking: schedule at endsAt', () {
      expect(decide(running), const ScheduleAlert(end, exact: true));
    });

    test('without precise alarms the alert is best-effort', () {
      expect(
        decide(running, exact: false),
        const ScheduleAlert(end, exact: false),
      );
    });

    test('in the foreground the in-app sound plays instead', () {
      expect(decide(running, foreground: true), const CancelAlert());
    });

    test('notifications denied: nothing scheduled (TIMER-7)', () {
      expect(decide(running, notifications: false), const CancelAlert());
    });

    test('paused, reset or idle: cancel', () {
      expect(decide(running.pause(t0 + 5000)), const CancelAlert());
      expect(decide(running.reset()), const CancelAlert());
      expect(decide(const RestTimerState.idle()), const CancelAlert());
    });

    test('finished in the background: keep the alert that is due', () {
      expect(decide(running, now: end), const KeepAlert());
      expect(decide(running, now: end + 60000), const KeepAlert());
      // TIMER-9: at zero the timer settles to idle, but it remembers it
      // completed, so the due notification is not cancelled (the Phase 7
      // race would come back otherwise).
      final settled = running.settle(end);
      expect(decide(settled, now: end + 1), const KeepAlert());
    });

    test('reset or Finish (idle without a completion) cancels', () {
      final settled = running.settle(end);
      expect(decide(settled.reset(), now: end + 1), const CancelAlert());
    });

    test('back in the foreground after it finished: clear it', () {
      expect(
        decide(running, now: end + 1, foreground: true),
        const CancelAlert(),
      );
      expect(
        decide(running.settle(end), now: end + 1, foreground: true),
        const CancelAlert(),
      );
    });

    test('adjusting moves the alert (+15 s)', () {
      final later = running.adjust(1, t0 + 2000);
      expect(decide(later), const ScheduleAlert(end + 15000, exact: true));
    });

    test('restart (Add set) schedules a fresh full run', () {
      final again = running.restart(t0 + 60000, restSeconds: 105);
      expect(
        decide(again, now: t0 + 61000),
        const ScheduleAlert(t0 + 60000 + 105000, exact: true),
      );
    });
  });

  group('hint (TIMER-7)', () {
    test('nothing until the user has been asked', () {
      expect(
        TimerAlerts.hint(
          asked: false,
          notificationsAllowed: false,
          exactAllowed: false,
        ),
        isNull,
      );
    });

    test('off when notifications are denied; late without precise alarms', () {
      expect(
        TimerAlerts.hint(
          asked: true,
          notificationsAllowed: false,
          exactAllowed: true,
        ),
        TimerAlertHint.off,
      );
      expect(
        TimerAlerts.hint(
          asked: true,
          notificationsAllowed: true,
          exactAllowed: false,
        ),
        TimerAlertHint.late,
      );
      expect(
        TimerAlerts.hint(
          asked: true,
          notificationsAllowed: true,
          exactAllowed: true,
        ),
        isNull,
      );
    });
  });

  group('ongoing countdown (TIMER-12)', () {
    OngoingAction ongoing(
      RestTimerState s, {
      int now = t0 + 1000,
      bool notifications = true,
    }) => TimerAlerts.ongoing(
      state: s,
      nowMillis: now,
      notificationsAllowed: notifications,
    );

    test('running: shown until endsAt, in the foreground and background', () {
      expect(ongoing(running), const ShowOngoing(end));
    });

    test('minus/plus while running: shown with the new end', () {
      final plus = running.adjust(1, t0 + 1000);
      expect(ongoing(plus), const ShowOngoing(end + 15000));
      final minus = running.adjust(-1, t0 + 1000);
      expect(ongoing(minus), const ShowOngoing(end - 15000));
    });

    test('resumed after a pause: shown with the end of the resumed run', () {
      final resumed = running
          .pause(t0 + 5000)
          .start(t0 + 9000, restSeconds: 105);
      expect(ongoing(resumed, now: t0 + 9000), const ShowOngoing(end + 4000));
    });

    test('paused, reset (or Finish) and idle: hidden', () {
      expect(ongoing(running.pause(t0 + 5000)), const HideOngoing());
      expect(ongoing(running.reset()), const HideOngoing());
      expect(ongoing(const RestTimerState.idle()), const HideOngoing());
    });

    test('at zero and after: hidden', () {
      expect(ongoing(running, now: end), const HideOngoing());
      expect(ongoing(running, now: end + 60000), const HideOngoing());
      expect(ongoing(running.settle(end), now: end), const HideOngoing());
    });

    test('notifications denied: nothing shown (TIMER-12, TIMER-7)', () {
      expect(ongoing(running, notifications: false), const HideOngoing());
    });
  });
}
