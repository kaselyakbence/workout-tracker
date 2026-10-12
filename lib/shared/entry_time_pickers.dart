import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../core/strings.dart';
import '../core/time.dart';
import '../domain/log_rules.dart';

/// "Now" as a zoned instant from the injected clock (TIME-6).
ZonedInstant zonedNow(WidgetRef ref) =>
    ZonedInstant.fromDateTime(ref.read(clockProvider).now());

/// Shows a short message in the app's snackbar.
void showAppSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Picks a new date for an entry time, keeping its wall-clock time and
/// converting with the zone rules for that date (TIME-4). Future values are
/// clamped to now with a message (TIME-5, D22). `null` when cancelled.
Future<ZonedInstant?> pickEntryDate(
  BuildContext context,
  WidgetRef ref,
  ZonedInstant current,
) async {
  final now = zonedNow(ref);
  final today = now.localDate;
  final w = current.wallClock;
  final picked = await showDatePicker(
    context: context,
    initialDate: DateTime(w.year, w.month, w.day),
    firstDate: DateTime(2000),
    lastDate: DateTime(today.year, today.month, today.day),
  );
  if (picked == null || !context.mounted) return null;
  final rules = ref.read(timeZoneRulesProvider);
  final date = LocalDate.fromDateTime(picked);
  final wanted = rules.fromWallClock(
    DateTime(date.year, date.month, date.day, w.hour, w.minute),
  );
  if (LogRules.isFuture(wanted, now)) {
    showAppSnack(context, Strings.noFutureTimes);
  }
  return LogRules.withDate(current, date, rules, now);
}

/// Picks a new time of day for an entry, keeping its date (TIME-4, TIME-5).
Future<ZonedInstant?> pickEntryTime(
  BuildContext context,
  WidgetRef ref,
  ZonedInstant current,
) async {
  final w = current.wallClock;
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: w.hour, minute: w.minute),
  );
  if (picked == null || !context.mounted) return null;
  final now = zonedNow(ref);
  final rules = ref.read(timeZoneRulesProvider);
  final d = current.localDate;
  final wanted = rules.fromWallClock(
    DateTime(d.year, d.month, d.day, picked.hour, picked.minute),
  );
  if (LogRules.isFuture(wanted, now)) {
    showAppSnack(context, Strings.noFutureTimes);
  }
  return LogRules.withTime(current, picked.hour, picked.minute, rules, now);
}
