import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/shared/widgets/typed_time_dialog.dart';

import '../helpers/pump_app.dart';
import 'log_test.dart' show openLog, stopTimer;

/// The Time card of a timed exercise (TIME-4 (sprint 8), boards 133, 134,
/// 136): −/+ in 5 s steps, the typed-time pop-up, 0:00 = No target, and
/// Add set saving a time set.
void main() {
  Finder timeValue(String text) =>
      find.bySemanticsLabel(Strings.typeValue('${Strings.fieldTime} $text'));

  testWidgets('Time only: the goal, −/+ by 5 s, Add set saves "0:45"', (
    tester,
  ) async {
    final env = await openLog(
      tester,
      setUp: (r) async {
        await r.settings.setAutoStartRestTimer(false);
        return r.exercises.create(
          name: 'Plank',
          type: ExerciseType.timed,
          timeGoalSeconds: 50,
        );
      },
    );
    expect(find.text(Strings.fieldTime), findsOneWidget);
    expect(find.text(Strings.fieldReps), findsNothing);
    expect(find.text(Strings.fieldWeightPlain), findsNothing);
    expect(timeValue('0:50'), findsOneWidget);
    expect(find.text(Strings.noTarget), findsNothing);

    await tester.tap(find.bySemanticsLabel(Strings.decreaseTime));
    await tester.pump();
    expect(timeValue('0:45'), findsOneWidget);
    await tester.tap(find.text(Strings.addSet));
    await settle(tester);
    expect(find.text('0:45'), findsNWidgets(2)); // the card and the set row

    final plank = (await db(
      tester,
      () => env.r.exercises.watchSummaries().first,
    )).single.exercise;
    expect(plank.timeGoalSeconds, 45, reason: 'Add set keeps the goal');
    final draft = (await db(tester, () => env.r.entries.draftFor(plank.id)))!;
    expect(draft.setData, const [SetData.timed(durationSeconds: 45)]);
    stopTimer(env.container);
  });

  testWidgets('0:00 is No target; Add set then asks for a time', (
    tester,
  ) async {
    final env = await openLog(
      tester,
      setUp: (r) => r.exercises.create(
        name: 'Dead Hang',
        type: ExerciseType.timed,
        timeGoalSeconds: 5,
      ),
    );
    await tester.tap(find.bySemanticsLabel(Strings.decreaseTime));
    await tester.pump();
    expect(timeValue('0:00'), findsOneWidget);
    expect(find.text(Strings.noTarget), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel(Strings.decreaseTime)),
      isSemantics(isEnabled: false),
    );
    await tester.tap(find.text(Strings.addSet));
    await settle(tester);
    expect(find.text(Strings.needOneSecond), findsOneWidget);
    expect(await db(tester, () => env.r.entries.watchDrafts().first), isEmpty);
  });

  testWidgets('the value opens the typed-time pop-up (POP-3)', (tester) async {
    await openLog(
      tester,
      setUp: (r) => r.exercises.create(name: 'Plank', type: ExerciseType.timed),
    );
    expect(timeValue('1:00'), findsOneWidget); // a new exercise: 1:00, A95
    await tester.tap(timeValue('1:00'));
    await tester.pumpAndSettle();
    expect(find.byType(TypedTimeDialog), findsOneWidget);
    expect(find.text(Strings.timeGoalNote), findsOneWidget);
    final fields = find.descendant(
      of: find.byType(TypedTimeDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), '1');
    await tester.enterText(fields.at(1), '30');
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    expect(timeValue('1:30'), findsOneWidget);
  });

  testWidgets('Time and weight: the cards side by side; the set reads '
      '"0:45 × 10 kg" (TIME-14)', (tester) async {
    final env = await openLog(
      tester,
      setUp: (r) async {
        await r.settings.setAutoStartRestTimer(false);
        final x = await r.exercises.create(
          name: 'Weighted Plank',
          type: ExerciseType.timed,
          useWeight: true,
          weightUnit: WeightUnit.kg,
          timeGoalSeconds: 45,
        );
        return x;
      },
    );
    final time = tester.getRect(find.text(Strings.fieldTime));
    final weight = tester.getRect(find.text(Strings.fieldWeightPlain));
    expect(time.top, closeTo(weight.top, 0.5));
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
    }
    await tester.pump();
    await tester.tap(find.text(Strings.addSet));
    await settle(tester);
    expect(find.text('0:45 × 10 kg'), findsOneWidget);
    stopTimer(env.container);
  });
}
