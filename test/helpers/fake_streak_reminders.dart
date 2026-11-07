import 'package:workoutlog/app/services/streak_reminders.dart';

/// Records the streak reminders instead of posting them.
class FakeStreakReminderNotifier implements StreakReminderNotifier {
  /// Every list passed to [replace], in order.
  final calls = <List<ScheduledReminder>>[];

  /// What is scheduled now.
  List<ScheduledReminder> get scheduled =>
      calls.isEmpty ? const [] : calls.last;

  @override
  Future<void> replace(List<ScheduledReminder> reminders) async =>
      calls.add(reminders);
}

/// Counts the "Open Android settings" taps.
class FakeSystemSettingsOpener implements SystemSettingsOpener {
  int opened = 0;

  @override
  Future<void> openNotificationSettings() async => opened++;
}
