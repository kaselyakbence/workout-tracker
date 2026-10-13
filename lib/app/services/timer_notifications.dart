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
}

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

  @override
  Future<void> init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> notificationsAllowed() async {
    await init();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<bool> requestNotifications() async {
    await init();
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<bool> exactAllowed() async {
    await init();
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  @override
  Future<void> requestExact() async {
    await init();
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> schedule(int atMillis, {required bool exact}) async {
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
  }

  @override
  Future<void> cancel() async {
    await init();
    await _plugin.cancel(id: _id);
  }
}

final timerNotifierProvider = Provider<TimerNotifier>(
  (ref) => LocalTimerNotifier(),
);
