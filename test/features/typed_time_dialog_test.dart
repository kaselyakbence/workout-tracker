import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/rest_timer.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';
import 'package:workoutlog/shared/widgets/app_button.dart';
import 'package:workoutlog/shared/widgets/typed_time_dialog.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'log_test.dart' show openLog, stopTimer;

/// The typed-time pop-up (POP-1 to POP-5; boards 137, 151 to 154).
void main() {
  Finder field(int i) => find
      .descendant(
        of: find.byType(TypedTimeDialog),
        matching: find.byType(TextField),
      )
      .at(i);

  Future<void> type(WidgetTester tester, String min, String sec) async {
    await tester.enterText(field(0), min);
    await tester.enterText(field(1), sec);
    await tester.tap(find.text(Strings.save));
    await settle(tester);
  }

  Future<Exercise> bench(TestRepos r) async {
    final x = await r.exercises.create(name: 'Bench Press');
    await r.exercises.setRestSeconds(x.id, 105);
    return x;
  }

  Finder restNumber(String time) =>
      find.bySemanticsLabel(Strings.restTimeTap(time));

  testWidgets('POP-1: title, note, min and sec, Cancel outlined and Save '
      'filled, each half the width, 54 tall', (tester) async {
    await openLog(tester, setUp: bench);
    await tester.tap(restNumber('01:45'));
    await settle(tester);

    expect(find.byType(TypedTimeDialog), findsOneWidget);
    expect(find.text(Strings.fieldRestTime), findsWidgets);
    expect(find.text(Strings.restTimeNote), findsOneWidget);
    expect(find.text(Strings.typedTimeMinutes), findsOneWidget);
    expect(find.text(Strings.typedTimeSeconds), findsOneWidget);
    expect(tester.widget<TextField>(field(0)).controller!.text, '1');
    expect(tester.widget<TextField>(field(1)).controller!.text, '45');

    Size button(String label) => tester.getSize(
      find.ancestor(of: find.text(label), matching: find.byType(AppButton)),
    );
    expect(button(Strings.cancel).height, 54);
    expect(button(Strings.save).height, 54);
    expect(button(Strings.cancel).width, button(Strings.save).width);
    expect(
      tester
          .widget<AppButton>(
            find.ancestor(
              of: find.text(Strings.cancel),
              matching: find.byType(AppButton),
            ),
          )
          .kind,
      AppButtonKind.secondary,
    );
    expect(tester.getSize(field(0)).height, 56);

    // Cancel changes nothing.
    await tester.tap(find.text(Strings.cancel));
    await settle(tester);
    expect(find.byType(TypedTimeDialog), findsNothing);
    expect(restNumber('01:45'), findsOneWidget);
  });

  testWidgets('POP-4 idle: typing sets this exercise\'s own rest time, '
      'kept exactly (1:07)', (tester) async {
    late Exercise made;
    final env = await openLog(
      tester,
      setUp: (r) async => made = await bench(r),
    );
    await tester.tap(restNumber('01:45'));
    await settle(tester);
    await type(tester, '1', '7');
    expect(restNumber('01:07'), findsOneWidget);
    final x = (await tester.runAsync(() => env.r.exercises.byId(made.id)))!;
    expect(x.restSeconds, 67);
    expect(env.container.read(restTimerProvider).status, RestTimerStatus.idle);
  });

  testWidgets('POP-2: seconds above 59 carry; empty counts as 0', (
    tester,
  ) async {
    await openLog(tester, setUp: bench);
    await tester.tap(restNumber('01:45'));
    await settle(tester);
    await type(tester, '', '90');
    expect(restNumber('01:30'), findsOneWidget);
  });

  testWidgets('POP-4 running: the running note; typing sets the time left '
      'and the rest time', (tester) async {
    late Exercise made;
    final env = await openLog(
      tester,
      setUp: (r) async => made = await bench(r),
    );
    await tester.tap(find.bySemanticsLabel(Strings.startRestTimer));
    await tester.pump();
    env.clock.advance(const Duration(seconds: 33)); // 1:12 left
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(restNumber('01:12'));
    await settle(tester);
    expect(find.text(Strings.restTimeRunningNote), findsOneWidget);
    expect(tester.widget<TextField>(field(0)).controller!.text, '1');
    expect(tester.widget<TextField>(field(1)).controller!.text, '12');
    await type(tester, '0', '45');
    final t = env.container.read(restTimerProvider);
    expect(t.status, RestTimerStatus.running);
    expect(
      t.displaySeconds(env.clock.now().millisecondsSinceEpoch, restSeconds: 1),
      45,
    );
    final x = (await tester.runAsync(() => env.r.exercises.byId(made.id)))!;
    expect(x.restSeconds, 45);
    stopTimer(env.container);
  });

  testWidgets('POP-4: 0:00 means no rest: Add set does not start the timer', (
    tester,
  ) async {
    final env = await openLog(tester, setUp: bench);
    await tester.tap(restNumber('01:45'));
    await settle(tester);
    await type(tester, '0', '00');
    expect(restNumber('00:00'), findsOneWidget);
    await tester.tap(find.text(Strings.addSet));
    await settle(tester);
    expect(env.container.read(restTimerProvider).status, RestTimerStatus.idle);
    expect(restNumber('00:00'), findsOneWidget);
    // Plus from 0:00 goes to 0:15 (Q90).
    await tester.tap(find.bySemanticsLabel(Strings.increaseRestTime));
    await settle(tester);
    expect(restNumber('00:15'), findsOneWidget);
    stopTimer(env.container);
  });

  testWidgets('POP-4 (board 154): Edit exercise\'s Rest time value opens '
      'the pop-up with its own note', (tester) async {
    useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final x = (await tester.runAsync(() => bench(r)))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.editExercise(x.id),
    );
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(Strings.restTimeTap('01:45')));
    await settle(tester);
    expect(find.text(Strings.restTimeEditNote), findsOneWidget);
    await type(tester, '12', '30');
    expect(find.text('12:30'), findsOneWidget);
    await tester.tap(find.text(Strings.saveChanges));
    await settle(tester);
    final saved = (await tester.runAsync(() => r.exercises.byId(x.id)))!;
    expect(saved.restSeconds, 750);
  });

  testWidgets('POP-5 (board 153): the cardio Duration card, minutes above '
      '59', (tester) async {
    useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final x = (await tester.runAsync(
      () => r.exercises.create(name: 'Treadmill', type: ExerciseType.cardio),
    ))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.exercise(x.id),
    );
    await settle(tester);
    // Since Y6 the Duration card is a stepper card: its number opens it.
    await tester.tap(
      find.bySemanticsLabel(Strings.typeValue('Duration 00:00')),
    );
    await settle(tester);
    expect(find.text(Strings.durationNote), findsOneWidget);
    expect(tester.widget<TextField>(field(0)).controller!.text, '0');
    expect(tester.widget<TextField>(field(1)).controller!.text, '00');
    await type(tester, '100', '0');
    final draft = (await tester.runAsync(() => r.entries.draftFor(x.id)))!;
    expect(draft.entry.durationSeconds, 6000);
  });
}
