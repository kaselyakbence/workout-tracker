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
}
