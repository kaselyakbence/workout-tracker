import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/strings.dart';

/// The rest-timer notification while the app is in the background
/// (TIMER-6/7). An interface so tests use a fake.
abstract interface class TimerNotifier {
  Future<void> init();

  /// Whether notifications may be shown (granted, or no runtime prompt on
  /// this Android version).
  Future<bool> notificationsAllowed();

  /// Asks for the notification permission (Android 13+); `true` if allowed.
  Future<bool> requestNotifications();

  /// Whether precise alarms ("Alarms & reminders") are allowed.
  Future<bool> exactAllowed();

  /// Opens the system "Alarms & reminders" setting for this app.
  Future<void> requestExact();

  Future<void> schedule(int atMillis, {required bool exact});

  Future<void> cancel();

  /// The ongoing countdown to [endsAtMillis] (TIMER-12); [nowMillis] from
  /// the Clock sets when the system removes it. Posting it again
  /// replaces it silently.
  Future<void> showOngoing(
    int endsAtMillis, {
    required int nowMillis,
    required String title,
  });

  Future<void> hideOngoing();

  /// The hold on the stopwatch (TIME-12 (sprint 8)): an ongoing
  /// notification whose chronometer counts up from [startedAtMillis], with
  /// a Stop action. Posting it again replaces it silently.
  Future<void> showHold({
    required int startedAtMillis,
    required String title,
    required String body,
  });

  Future<void> hideHold();

  /// The goal alert at [atMillis], with the rest timer's sound (TIME-7).
  Future<void> scheduleHoldGoal(
    int atMillis, {
    required bool exact,
    required String title,
  });

  Future<void> cancelHoldGoal();

  /// Taps on the hold's notifications while the app runs.
  Stream<HoldTap> get holdTaps;

  /// The tap on a hold notification that launched the app, if any.
  Future<HoldTap?> launchHoldTap();
}

/// What a tap on a hold notification asks for (TIME-12, A96).
enum HoldTap {
  /// The notification itself: show the stopwatch.
  open,

  /// Its Stop action: stop the hold and show the result view.
  stop;

  static const payload = 'hold';
  static const stopAction = 'hold_stop';

  /// The tap a notification response stands for; null for any other
  /// notification (the rest timer's, the streak reminders).
  static HoldTap? of(String? payload, String? actionId) =>
      payload != HoldTap.payload
      ? null
      : actionId == stopAction
      ? HoldTap.stop
      : HoldTap.open;
}

final _holdTaps = StreamController<HoldTap>.broadcast();

void _onResponse(NotificationResponse response) {
  final tap = HoldTap.of(response.payload, response.actionId);
  if (tap != null) _holdTaps.add(tap);
}

/// The plugin keeps **one** response callback, the one given to the last
/// `initialize`: every notifier of the app initialises through here, so
/// none of them drops the hold's taps.
Future<void> initNotificationPlugin(FlutterLocalNotificationsPlugin plugin) =>
    plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: _onResponse,
    );

/// `flutter_local_notifications`: one channel, one notification id, the
/// bundled beep as its sound. No network, no boot receiver (a rest timer
/// never outlives a reboot).
final class LocalTimerNotifier implements TimerNotifier {
  LocalTimerNotifier() : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _id = 1;
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'rest_timer',
      Strings.restTimerChannel,
      channelDescription: Strings.restTimerChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
      sound: RawResourceAndroidNotificationSound('rest_done'),
    ),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Plugin failures (no platform implementation, a vendor quirk) must
  /// never break the in-app timer (TIMER-7): they read as "not allowed".
  Future<T> _safe<T>(Future<T> Function() body, T fallback) async {
    try {
      return await body();
    } on Object {
      return fallback;
    }
  }

  @override
  Future<void> init() => _safe(() async {
    if (_ready) return;
    await initNotificationPlugin(_plugin);
    _ready = true;
  }, null);

  @override
  Future<bool> notificationsAllowed() => _safe(() async {
    await init();
    return await _android?.areNotificationsEnabled() ?? false;
  }, false);

  @override
  Future<bool> requestNotifications() => _safe(() async {
    await init();
    return await _android?.requestNotificationsPermission() ?? false;
  }, false);

  @override
  Future<bool> exactAllowed() => _safe(() async {
    await init();
    return await _android?.canScheduleExactNotifications() ?? false;
  }, false);

  @override
  Future<void> requestExact() => _safe(() async {
    await init();
    await _android?.requestExactAlarmsPermission();
  }, null);

  @override
  Future<void> schedule(int atMillis, {required bool exact}) => _safe(() async {
    await init();
    await _plugin.zonedSchedule(
      id: _id,
      title: Strings.restOverTitle,
      body: Strings.restOverBody,
      // An absolute instant: UTC needs no time-zone database.
      scheduledDate: tz.TZDateTime.fromMillisecondsSinceEpoch(tz.UTC, atMillis),
      notificationDetails: _details,
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }, null);

  @override
  Future<void> cancel() => _safe(() async {
    await init();
    await _plugin.cancel(id: _id);
  }, null);

  /// Its own id, so the "rest is over" alert (id 1) never replaces or
  /// cancels it, and its own low-importance channel: no sound, no
  /// heads-up, just the countdown in the shade.
  static const _ongoingId = 2;

  @override
  Future<void> showOngoing(
    int endsAtMillis, {
    required int nowMillis,
    required String title,
  }) => _safe(() async {
    await init();
    final left = endsAtMillis - nowMillis;
    if (left <= 0) return;
    await _plugin.show(
      id: _ongoingId,
      title: title,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'rest_countdown',
          Strings.restCountdownChannel,
          channelDescription: Strings.restCountdownChannelDescription,
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          silent: true,
          onlyAlertOnce: true,
          // The system ticks the countdown; nothing runs in the app.
          when: endsAtMillis,
          usesChronometer: true,
          chronometerCountDown: true,
          // Removed at zero by the system even if the app is frozen or
          // gone (the alert at zero is the other notification).
          timeoutAfter: left,
        ),
      ),
    );
  }, null);

  @override
  Future<void> hideOngoing() => _safe(() async {
    await init();
    await _plugin.cancel(id: _ongoingId);
  }, null);

  /// The hold's two notifications have their own ids, so the rest timer's
  /// never replace them; they use the rest timer's two channels (TIME-12).
  static const _holdId = 3;
  static const _holdGoalId = 4;

  @override
  Future<void> showHold({
    required int startedAtMillis,
    required String title,
    required String body,
  }) => _safe(() async {
    await init();
    await _plugin.show(
      id: _holdId,
      title: title,
      body: body,
      payload: HoldTap.payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'rest_countdown',
          Strings.restCountdownChannel,
          channelDescription: Strings.restCountdownChannelDescription,
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          silent: true,
          onlyAlertOnce: true,
          // The system counts the time up; nothing runs in the app.
          when: startedAtMillis,
          usesChronometer: true,
          actions: const [
            AndroidNotificationAction(
              HoldTap.stopAction,
              Strings.stop,
              showsUserInterface: true,
              cancelNotification: false,
            ),
          ],
        ),
      ),
    );
  }, null);

  @override
  Future<void> hideHold() => _safe(() async {
    await init();
    await _plugin.cancel(id: _holdId);
  }, null);

  @override
  Future<void> scheduleHoldGoal(
    int atMillis, {
    required bool exact,
    required String title,
  }) => _safe(() async {
    await init();
    await _plugin.zonedSchedule(
      id: _holdGoalId,
      title: title,
      body: Strings.holdGoalBody,
      payload: HoldTap.payload,
      scheduledDate: tz.TZDateTime.fromMillisecondsSinceEpoch(tz.UTC, atMillis),
      notificationDetails: _details,
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }, null);

  @override
  Future<void> cancelHoldGoal() => _safe(() async {
    await init();
    await _plugin.cancel(id: _holdGoalId);
  }, null);

  @override
  Stream<HoldTap> get holdTaps => _holdTaps.stream;

  @override
  Future<HoldTap?> launchHoldTap() => _safe(() async {
    await init();
    final details = await _plugin.getNotificationAppLaunchDetails();
    final response = details?.notificationResponse;
    if (details?.didNotificationLaunchApp != true || response == null) {
      return null;
    }
    return HoldTap.of(response.payload, response.actionId);
  }, null);
}

final timerNotifierProvider = Provider<TimerNotifier>(
  (ref) => LocalTimerNotifier(),
);
