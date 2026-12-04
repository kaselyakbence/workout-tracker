import 'dart:async';

import 'package:workoutlog/app/services/timer_notifications.dart';

/// Records scheduled rest-timer notifications instead of posting them.
class FakeTimerNotifier implements TimerNotifier {
  FakeTimerNotifier({
    this.grantNotifications = true,
    this.exact = true,
    this.allowed = false,
  });

  /// What the permission prompt answers.
  bool grantNotifications;
  bool exact;

  /// Whether notifications are allowed now (Android settings).
  bool allowed;
  int requests = 0;
  int exactRequests = 0;

  /// Calls in order: `schedule(at, exact)` or `cancel`.
  final log = <String>[];
  ({int at, bool exact})? pending;

  @override
  Future<void> init() async {}

  @override
  Future<bool> notificationsAllowed() async => allowed;

  @override
  Future<bool> requestNotifications() async {
    requests++;
    allowed = grantNotifications;
    return allowed;
  }

  @override
  Future<bool> exactAllowed() async => exact;

  @override
  Future<void> requestExact() async => exactRequests++;

  @override
  Future<void> schedule(int atMillis, {required bool exact}) async {
    log.add('schedule($atMillis, $exact)');
    pending = (at: atMillis, exact: exact);
  }

  @override
  Future<void> cancel() async {
    log.add('cancel');
    pending = null;
  }

  /// The ongoing countdown (TIMER-12): calls in order, `show(endsAt, title)`
  /// or `hide`, and what is in the shade now.
  final ongoingLog = <String>[];
  ({int endsAt, String title})? ongoing;

  @override
  Future<void> showOngoing(
    int endsAtMillis, {
    required int nowMillis,
    required String title,
  }) async {
    ongoingLog.add('show($endsAtMillis, $title)');
    ongoing = (endsAt: endsAtMillis, title: title);
  }

  @override
  Future<void> hideOngoing() async {
    ongoingLog.add('hide');
    ongoing = null;
  }

  /// The hold (TIME-12): calls in order, `showHold(start, title, body)`,
  /// `hideHold`, `goal(at, exact, title)` or `cancelGoal`, and what is in
  /// the shade or scheduled now.
  final holdLog = <String>[];
  ({int startedAt, String title, String body})? hold;
  ({int at, bool exact, String title})? holdGoal;

  @override
  Future<void> showHold({
    required int startedAtMillis,
    required String title,
    required String body,
  }) async {
    holdLog.add('showHold($startedAtMillis, $title, $body)');
    hold = (startedAt: startedAtMillis, title: title, body: body);
  }

  @override
  Future<void> hideHold() async {
    holdLog.add('hideHold');
    hold = null;
  }

  @override
  Future<void> scheduleHoldGoal(
    int atMillis, {
    required bool exact,
    required String title,
  }) async {
    holdLog.add('goal($atMillis, $exact, $title)');
    holdGoal = (at: atMillis, exact: exact, title: title);
  }

  @override
  Future<void> cancelHoldGoal() async {
    holdLog.add('cancelGoal');
    holdGoal = null;
  }

  /// Taps to deliver: add to it in a test as the system would.
  final taps = StreamController<HoldTap>.broadcast();

  /// The tap that "launched" the app.
  HoldTap? launchTap;

  @override
  Stream<HoldTap> get holdTaps => taps.stream;

  @override
  Future<HoldTap?> launchHoldTap() async => launchTap;
}
