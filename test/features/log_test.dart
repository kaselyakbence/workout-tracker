import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/validation/number_input.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';
import 'package:workoutlog/shared/widgets/icon_square_button.dart';

import '../helpers/fake_alert_sound.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// Opens [exercise]'s Log tab over a fresh database prepared by [setUp].
Future<
  ({
    TestRepos r,
    FakeClock clock,
    FakeAlertSound sound,
    ProviderContainer container,
  })
>
openLog(
  WidgetTester tester, {
  required Future<Exercise> Function(TestRepos r) setUp,
}) async {
  useTallView(tester); // every row on screen, so semantics finders work
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final sound = FakeAlertSound();
  final exercise = (await tester.runAsync(() async {
    await r.settings.setWeightUnit(WeightUnit.lb);
    return setUp(r);
  }))!;
  final container = await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    sound: sound,
    location: Routes.exercise(exercise.id),
  );
  await settle(tester);
  return (r: r, clock: clock, sound: sound, container: container);
}

void main() {
  testWidgets('empty variant (18): zeros, "No sets yet", Finish disabled', (
    tester,
  ) async {
    await openLog(
      tester,
      setUp: (r) => r.exercises.create(name: 'Incline Dumbbell Press'),
    );
    expect(find.text('Incline Dumbbell Press'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2));
    expect(find.text(Strings.noSetsTitle), findsOneWidget);
    expect(find.text(Strings.noSetsBody), findsOneWidget);
    // LOG-1': no date/time chips; the button has no dot (LOG-12).
    expect(find.text('12/10/2026'), findsNothing);
    expect(find.bySemanticsLabel(Strings.changeDateTime), findsOneWidget);
    expect(find.byKey(const ValueKey('dateTimeChangedDot')), findsNothing);
    expect(find.text('THIS SESSION'), findsOneWidget);
    expect(find.text('01:45'), findsOneWidget);
    expect(
      tester.getSemantics(find.text(Strings.finishExercise)),
      isSemantics(isEnabled: false),
    );
  });

  testWidgets('Add set needs reps >= 1 (LOG-4)', (tester) async {
    final env = await openLog(
      tester,
      setUp: (r) => r.exercises.create(name: 'Squat'),
    );
    await tester.tap(find.text(Strings.addSet));
    await settle(tester);
    expect(find.text(Strings.needOneRep), findsOneWidget);
    expect(await db(tester, () => env.r.entries.watchDrafts().first), isEmpty);
  });

  testWidgets('add sets, values stay, timer starts, finish goes Home', (
    tester,
  ) async {
    final env = await openLog(
      tester,
      setUp: (r) => r.exercises.create(name: 'Bench Press'),
    );
    final bench = (await db(
      tester,
      () => env.r.exercises.watchSummaries().first,
    )).single.exercise;

    // 8 reps x 88 lb via steppers and typed input.
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
    }
    await tester.tap(find.bySemanticsLabel(RegExp('^Weight')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '88');
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    expect(find.text('8'), findsOneWidget);
    expect(find.text('88'), findsOneWidget);

    await tester.tap(find.text(Strings.addSet));
    await settle(tester);
    await tester.tap(find.text(Strings.addSet));
    await settle(tester);

    // Persisted immediately as a draft (LOG-9, DRAFT-2); values stayed.
    final draft = (await db(tester, () => env.r.entries.draftFor(bench.id)))!;
    expect(draft.entry.status, EntryStatus.draft);
    expect(draft.sets, hasLength(2));
    expect(
      UnitConverter.kgToDisplay(draft.sets.first.weightKg!, WeightUnit.lb),
      closeTo(88, 1e-9),
    );
    expect(find.text('8 reps × 88 lb'), findsNWidgets(2));
    expect(find.text('2 sets'), findsOneWidget);

    // The timer started automatically (TIMER-1).
    expect(find.bySemanticsLabel(Strings.pauseRestTimer), findsOneWidget);

    // Remove set 1; the other renumbers (LOG-5).
    // TalkBack gets a separate "Delete set 1" action on each row.
    expect(find.bySemanticsLabel(Strings.deleteSet(1)), findsOneWidget);
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is IconSquareButton && w.semanticLabel == Strings.deleteSet(1),
      ),
    );
    await settle(tester);
    expect(find.text('1 set'), findsOneWidget);

    await tester.tap(find.text(Strings.finishExercise));
    await settle(tester);
    final finished = await db(
      tester,
      () => env.r.entries.watchFinishedForExercise(bench.id).first,
    );
    expect(finished.single.sets, hasLength(1));
    expect(
      finished.single.entry.performedAt.localDate,
      LocalDate(2026, 10, 12),
    );
    expect(find.text(Strings.navHome), findsOneWidget); // landed on Home
    stopTimer(env.container);
  });

  testWidgets(
    'reopening loads the draft and starts from its last set (LOG-8)',
    (tester) async {
      await openLog(
        tester,
        setUp: (r) async {
          final x = await r.exercises.create(name: 'Bench Press');
          final at = ZonedInstant.fromDateTime(DateTime(2026, 10, 11, 17));
          for (final reps in [8, 8, 6]) {
            await r.entries.addDraftSet(
              exerciseId: x.id,
              set: SetData(
                reps: reps,
                weightKg: UnitConverter.displayToKg(88, WeightUnit.lb),
              ),
              performedAt: at,
              notes: 'heavy',
            );
          }
          return x;
        },
      );
      expect(find.text('3 sets'), findsOneWidget);
      expect(find.text('6'), findsOneWidget); // Q8: the draft's last set
      expect(find.text('88'), findsOneWidget);
      // Done yesterday, created today: the changed time shows (LOG-12).
      expect(find.text('THIS SESSION · 11/10 17:00'), findsOneWidget);
      // LOG-1 (sprint 5): the note sits behind the button, which has a dot.
      expect(find.text('heavy'), findsNothing);
      expect(find.bySemanticsLabel(Strings.editNote), findsOneWidget);
      expect(find.byKey(const ValueKey('noteDot')), findsOneWidget);
      expect(
        tester.getSemantics(find.text(Strings.finishExercise)),
        isSemantics(isEnabled: true),
      );
    },
  );

  testWidgets('the note button opens a sheet that saves the note with the '
      'draft (LOG-1 (sprint 5), Q52)', (tester) async {
    final env = await openLog(
      tester,
      setUp: (r) => r.exercises.create(name: 'Bench Press'),
    );
    Future<String?> stored() async => (await db(
      tester,
      () => env.r.entries.watchDrafts().first,
    )).single.entry.notes;
    Finder field() => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    );
    // No button before the first set: a note alone makes no draft.
    expect(find.bySemanticsLabel(Strings.addNote), findsNothing);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
    await tester.tap(find.text(Strings.addSet));
    await settle(tester);
    expect(find.byKey(const ValueKey('noteDot')), findsNothing);

    // Cancel keeps nothing.
    await tester.tap(find.bySemanticsLabel(Strings.addNote));
    await settle(tester);
    expect(find.text(Strings.addNote), findsOneWidget); // the sheet's title
    await tester.enterText(field(), 'dropped');
    await tester.tap(find.text(Strings.cancel));
    await settle(tester);
    expect(await stored(), isNull);

    // Save writes it once, trimmed; the button gets its dot.
    await tester.tap(find.bySemanticsLabel(Strings.addNote));
    await settle(tester);
    await tester.enterText(field(), '  felt strong ');
    await tester.tap(find.text(Strings.save));
    await settle(tester);
    expect(await stored(), 'felt strong');
    expect(find.byKey(const ValueKey('noteDot')), findsOneWidget);

    // Edit note opens with the text; saving it empty clears the note.
    await tester.tap(find.bySemanticsLabel(Strings.editNote));
    await settle(tester);
    expect(find.text(Strings.editNote), findsOneWidget);
    expect(find.text('felt strong'), findsOneWidget);
    await tester.enterText(field(), '');
    await tester.tap(find.text(Strings.save));
    await settle(tester);
    expect(await stored(), isNull);
    expect(find.byKey(const ValueKey('noteDot')), findsNothing);
    expect(find.bySemanticsLabel(Strings.addNote), findsOneWidget);
    stopTimer(env.container);
  });

  testWidgets('from a run that has ended, the header is the plain title '
      '(LOG-2 (sprint 5))', (tester) async {
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final bench = (await tester.runAsync(
      () => r.exercises.create(name: 'Bench Press'),
    ))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.exerciseInRun(bench.id),
    );
    await settle(tester);
    expect(
      tester.getSemantics(find.text('Bench Press')),
      isSemantics(label: 'Bench Press', isHeader: true, isButton: false),
    );
    expect(find.textContaining(' of '), findsNothing);
  });

  testWidgets('reps-only exercise shows only the Reps card', (tester) async {
    final env = await openLog(
      tester,
      setUp: (r) =>
          r.exercises.create(name: 'Pull-up', type: ExerciseType.repsOnly),
    );
    expect(find.text(Strings.fieldReps), findsOneWidget);
    expect(find.text(Strings.fieldWeightPlain), findsNothing);
    expect(find.bySemanticsLabel(Strings.useKg), findsNothing);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
    }
    await tester.tap(find.text(Strings.addSet));
    await settle(tester);
    expect(find.text('5 reps'), findsOneWidget);
    stopTimer(env.container);
  });

  testWidgets('reps-only exercise also has the date/time button (LOG-11)', (
    tester,
  ) async {
    await openLog(
      tester,
      setUp: (r) =>
          r.exercises.create(name: 'Pull-up', type: ExerciseType.repsOnly),
    );
    expect(find.bySemanticsLabel(Strings.changeDateTime), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(Strings.changeDateTime));
    await tester.pumpAndSettle();
    expect(find.text(Strings.dateTimeTitle), findsOneWidget);
  });

  testWidgets('changing the unit changes display only (UNIT-6)', (
    tester,
  ) async {
    final env = await openLog(
      tester,
      setUp: (r) async {
        final x = await r.exercises.create(name: 'Bench Press');
        await r.entries.addDraftSet(
          exerciseId: x.id,
          set: SetData(
            reps: 8,
            weightKg: UnitConverter.displayToKg(88, WeightUnit.lb),
          ),
          performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 16)),
        );
        return x;
      },
    );
    expect(find.text('8 reps × 88 lb'), findsOneWidget);
    final before = (await db(
      tester,
      () => env.r.entries.watchDrafts().first,
    )).single.sets.single.weightKg;

    await db(tester, () => env.r.settings.setWeightUnit(WeightUnit.kg));
    await settle(tester);
    expect(find.text('8 reps × 39.9 kg'), findsOneWidget);
    // The switch follows the Settings unit (the exercise has none).
    expect(
      tester.getSemantics(find.bySemanticsLabel(Strings.useKg)),
      isSemantics(isSelected: true),
    );
    final after = (await db(
      tester,
      () => env.r.entries.watchDrafts().first,
    )).single.sets.single.weightKg;
    expect(after, before); // stored kg untouched
  });

  testWidgets('removing the last set deletes the draft (LOG-10)', (
    tester,
  ) async {
    final env = await openLog(
      tester,
      setUp: (r) async {
        final x = await r.exercises.create(name: 'Bench Press');
        await r.entries.addDraftSet(
          exerciseId: x.id,
          set: const SetData(reps: 5, weightKg: 40),
          performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 16)),
        );
        return x;
      },
    );
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is IconSquareButton && w.semanticLabel == Strings.deleteSet(1),
      ),
    );
    await settle(tester);
    expect(find.text(Strings.noSetsTitle), findsOneWidget);
    expect(await db(tester, () => env.r.entries.watchDrafts().first), isEmpty);
    expect(
      tester.getSemantics(find.text(Strings.finishExercise)),
      isSemantics(isEnabled: false),
    );
  });

  testWidgets('the timer starts from the Settings default (TIMER-1, SET-3)', (
    tester,
  ) async {
    await openLog(
      tester,
      setUp: (r) async {
        await r.settings.setRestSeconds(90);
        return r.exercises.create(name: 'Bench');
      },
    );
    expect(find.text('01:30'), findsOneWidget);
  });

  testWidgets('typed weight rejects bad input inline (UNIT-5)', (tester) async {
    await openLog(tester, setUp: (r) => r.exercises.create(name: 'Bench'));
    await tester.tap(find.bySemanticsLabel(RegExp('^Weight')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '12.345');
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    expect(
      find.text(Strings.numberError(NumberInputError.tooManyDecimals)),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '62,5');
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    expect(find.text('62.5'), findsOneWidget);
  });

  testWidgets('rest timer: sound at zero, survives leaving the screen', (
    tester,
  ) async {
    final env = await openLog(
      tester,
      setUp: (r) => r.exercises.create(name: 'Bench'),
    );
    await tester.tap(find.bySemanticsLabel(Strings.startRestTimer));
    await tester.pump();

    // Leave the Log screen; the timer is app-global (TIMER-5).
    final container = env.container;
    container.read(routerProvider).go(Routes.settings);
    await tester.pumpAndSettle();

    env.clock.advance(const Duration(seconds: 104));
    await tester.pump(const Duration(seconds: 104));
    expect(env.sound.plays, 0);
    env.clock.advance(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(env.sound.plays, 1);

    // TIMER-9: back to idle at once, remembering it completed; the bar
    // shows the rest time again, never 00:00.
    final state = container.read(restTimerProvider);
    final now = env.clock.now().millisecondsSinceEpoch;
    expect(state.isIdle(now), isTrue);
    expect(state.completed, isTrue);
    expect(state.displaySeconds(now, restSeconds: 105), 105);
  });
}

/// Stops the app-global rest timer so no completion Timer is left pending
/// when the test ends.
void stopTimer(ProviderContainer container) =>
    container.read(restTimerProvider.notifier).reset();
