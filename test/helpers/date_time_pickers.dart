import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/strings.dart';

/// Helpers for the date/time button and modal (LOG-11), shared by the
/// strength and cardio Log screens.

/// The changed-time dot on the date/time button (LOG-12).
final dateTimeChangedDot = find.byKey(const ValueKey('dateTimeChangedDot'));

/// Opens the date and time modal from the bottom bar's button.
Future<void> openDateTimeModal(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel(Strings.changeDateTime));
  await tester.pumpAndSettle();
}

/// Picks day [day] of the shown month in the platform date picker.
Future<void> pickDay(WidgetTester tester, String dateLabel, int day) async {
  await tester.tap(find.bySemanticsLabel(Strings.dateChip(dateLabel)));
  await tester.pumpAndSettle();
  await tester.tap(find.text('$day'));
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// Picks [hour]:[minute] (24 h) for the field showing [timeLabel], typed
/// in the platform time picker's input mode. The picker follows the
/// Material localizations, which may use a 12-hour clock with AM/PM.
Future<void> pickTime(
  WidgetTester tester,
  String timeLabel,
  int hour,
  int minute,
) async {
  await tester.tap(find.bySemanticsLabel(Strings.timeChip(timeLabel)));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.keyboard_outlined));
  await tester.pumpAndSettle();
  final picker = find.byType(TimePickerDialog);
  final fields = find.descendant(of: picker, matching: find.byType(TextField));
  final amPm = find.descendant(of: picker, matching: find.text('PM'));
  final twelve = amPm.evaluate().isNotEmpty;
  final shown = twelve ? (hour % 12 == 0 ? 12 : hour % 12) : hour;
  await tester.enterText(fields.at(0), '$shown');
  await tester.enterText(fields.at(1), '$minute'.padLeft(2, '0'));
  if (twelve) {
    await tester.tap(
      find.descendant(of: picker, matching: find.text(hour < 12 ? 'AM' : 'PM')),
    );
  }
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  expect(picker, findsNothing, reason: 'the picker accepted the time');
}
