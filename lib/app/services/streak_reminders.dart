import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/streak_reminders.dart';
import '../../domain/streaks.dart';
import '../providers.dart';
import 'timer_notifications.dart';

/// One streak reminder ready to post: its id, the instant (UTC ms) and
/// the texts (REM-5).
typedef ScheduledReminder = ({int id, int atMillis, String title, String body});

/// Posts the streak reminders (REM-6, REM-8). An interface so tests use a
/// fake.
abstract interface class StreakReminderNotifier {
  /// Cancels every streak reminder and schedules [reminders] instead.
  Future<void> replace(List<ScheduledReminder> reminders);
}

/// `flutter_local_notifications`, the plugin the rest timer uses: its own
/// channel (REM-6), inexact scheduling only, never the exact-alarm
/// permission (REM-8), no boot receiver (Q79: re-planned on the next
/// launch).
final class LocalStreakReminderNotifier implements StreakReminderNotifier {
  LocalStreakReminderNotifier() : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'streak_reminders',
      Strings.streakRemindersChannel,
      channelDescription: Strings.streakRemindersChannelDescription,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      category: AndroidNotificationCategory.reminder,
    ),
  );

  @override
  Future<void> replace(List<ScheduledReminder> reminders) async {
    // A plugin failure must never break the app: the reminders are
    // planned again on the next launch.
    try {
      if (!_ready) {
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          ),
        );
        _ready = true;
      }
      for (final p in await _plugin.pendingNotificationRequests()) {
        if (ReminderRules.isReminderId(p.id)) await _plugin.cancel(id: p.id);
      }
      for (final r in reminders) {
        await _plugin.zonedSchedule(
          id: r.id,
          title: r.title,
          body: r.body,
          // An absolute instant computed with the device's zone rules
          // (ReminderRules.plan): UTC needs no time-zone database.
          scheduledDate: tz.TZDateTime.fromMillisecondsSinceEpoch(
            tz.UTC,
            r.atMillis,
          ),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } on Object {
      return;
    }
  }
}

final streakReminderNotifierProvider = Provider<StreakReminderNotifier>(
  (ref) => LocalStreakReminderNotifier(),
);

/// Opens this app's notification settings in Android (REM-7's button).
abstract interface class SystemSettingsOpener {
  Future<void> openNotificationSettings();
}

/// Android: `MainActivity`'s `workouttracker/system` channel.
class PlatformSystemSettingsOpener implements SystemSettingsOpener {
  const PlatformSystemSettingsOpener();

  static const _channel = MethodChannel('workouttracker/system');

  @override
  Future<void> openNotificationSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('openNotificationSettings');
    } on PlatformException {
      // Nothing to open; the card stays as it is.
    }
  }
}

final systemSettingsOpenerProvider = Provider<SystemSettingsOpener>(
  (ref) => const PlatformSystemSettingsOpener(),
);

/// The stored switch and refusal flag (REM-11), live.
final reminderStateProvider = StreamProvider<ReminderState>(
  (ref) => ref.watch(installStateRepositoryProvider).watchStreakReminders(),
);

/// Whether notifications are allowed for the app, read again on every
/// return from the background (the user may have changed it in Android);
/// loading means unknown.
final notificationsAllowedProvider = FutureProvider<bool>((ref) {
  ref.watch(resumeCountProvider);
  return ref.watch(timerNotifierProvider).notificationsAllowed();
});

/// The reminders to have scheduled now (REM-3 to REM-5, REM-9): none while
/// the switch is off or notifications are refused; `null` while loading.
/// Re-planned when the switch, the permission, the finished entries
/// (finishing, deleting or back-dating a workout) or the week start
/// change, and on every return from the background (the app opening, a
/// new day, a time zone change).
final streakReminderPlanProvider = Provider<List<ScheduledReminder>?>((ref) {
  final state = ref.watch(reminderStateProvider).value;
  final allowed = ref.watch(notificationsAllowedProvider).value;
  if (state == null || allowed == null) return null;
  if (!ReminderRules.active(state, allowed: allowed)) return const [];
  final instants = ref.watch(finishedInstantsProvider).value;
  if (instants == null) return null;
  final weekStart = ref.watch(
    currentSettingsProvider.select((s) => s.weekStart),
  );
  ref.watch(resumeCountProvider);
  final plan = ReminderRules.plan(
    now: ZonedInstant.fromDateTime(ref.watch(clockProvider).now()),
    weekStart: weekStart,
    workouts: Workouts.spans(instants),
    zone: ref.watch(timeZoneRulesProvider),
  );
  return [for (final r in plan) StreakReminderTexts.of(r)];
});

/// REM-5's texts for a planned reminder.
abstract final class StreakReminderTexts {
  static ScheduledReminder of(PlannedReminder r) => switch (r.kind) {
    ReminderKind.atRisk => (
      id: r.id,
      atMillis: r.at.utcMillis,
      title: Strings.reminderAtRiskTitle(r.streak),
      body: Strings.reminderAtRiskBody(r.lastDay.weekday),
    ),
    ReminderKind.endsTomorrow => (
      id: r.id,
      atMillis: r.at.utcMillis,
      title: Strings.reminderEndsTitle,
      body: Strings.reminderEndsBody(r.streak),
    ),
  };
}

/// Keeps the scheduled streak reminders equal to the plan, at the app
/// root. The first plan after launch always applies, so reminders left by
/// an earlier install state are replaced or cancelled.
class StreakReminderWatcher extends ConsumerStatefulWidget {
  const StreakReminderWatcher({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<StreakReminderWatcher> createState() =>
      _StreakReminderWatcherState();
}

class _StreakReminderWatcherState extends ConsumerState<StreakReminderWatcher> {
  List<ScheduledReminder>? _applied;

  @override
  void initState() {
    super.initState();
    ref.listenManual<List<ScheduledReminder>?>(streakReminderPlanProvider, (
      _,
      next,
    ) {
      if (next == null || listEquals(next, _applied)) return;
      _applied = next;
      unawaited(ref.read(streakReminderNotifierProvider).replace(next));
    }, fireImmediately: true);
    // Allowed again in Android after a refusal: the refusal is forgotten,
    // so a later revocation shows the plain switch (REM-7).
    ref.listenManual<AsyncValue<bool>>(notificationsAllowedProvider, (_, next) {
      if (next.value != true) return;
      if (ref.read(reminderStateProvider).value?.denied != true) return;
      unawaited(
        ref.read(installStateRepositoryProvider).setRemindersDenied(false),
      );
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
