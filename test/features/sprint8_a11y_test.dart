import 'package:flutter/material.dart' hide Route;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/appearance.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';
import 'package:workoutlog/shared/widgets/app_switch.dart';
import 'package:workoutlog/shared/widgets/typed_time_dialog.dart';
import 'package:workoutlog/shared/widgets/warning_line.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

typedef Step = Future<void> Function(WidgetTester tester);
typedef Route = String Function(Map<String, String> ids);

/// Review round after Y5: TalkBack, targets and contrast on what sprint 8
/// added in Y2 to Y4 (the warning lines and the coral buttons, the
/// typed-time pop-up, the Time card and its play button, Count and Use
/// weight), in each of the eight palettes. The stopwatch has its own check
/// in `stopwatch_test.dart`.
void main() {
  Future<void> expectGuidelines(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
  }

  /// Bench Press (4 sessions at 60 kg), Push-Up (Reps only), Plank (Time),
  /// Weighted Plank (Time and weight) and 4 body weights of 72 kg.
  Future<ProviderContainer> open(
    WidgetTester tester,
    Route route, {
    required ThemeId theme,
    required ModeSetting mode,
  }) async {
    useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final ids = (await tester.runAsync(() async {
      await r.settings.setThemeId(theme);
      await r.settings.setMode(mode);
      await r.settings.setWeightUnit(WeightUnit.kg);
      await r.settings.setAutoStartRestTimer(false);
      await r.seeAllHints();
      final bench = await r.exercises.create(name: 'Bench Press');
      String? last;
      for (var i = 0; i < 4; i++) {
        final d = await r.entries.addDraftSet(
          exerciseId: bench.id,
          set: const SetData(reps: 8, weightKg: 60),
          performedAt: at(2026, 10, 1 + i, 17),
        );
        await r.entries.finishDraft(d.entry.id);
        last = d.entry.id;
      }
      final push = await r.exercises.create(
        name: 'Push-Up',
        type: ExerciseType.repsOnly,
      );
      final plank = await r.exercises.create(
        name: 'Plank',
        type: ExerciseType.timed,
        timeGoalSeconds: 60,
      );
      final weighted = await r.exercises.create(
        name: 'Weighted Plank',
        type: ExerciseType.timed,
        useWeight: true,
        timeGoalSeconds: 60,
      );
      for (var i = 0; i < 4; i++) {
        await r.body.add(
          BodyMeasurementInput(
            measuredAt: at(2026, 10, 1 + i, 8),
            weightKg: 72,
          ),
        );
      }
      // Y6: Stairmaster (Level per interval, Calories and Floors whole
      // session) with a finished session of three intervals.
      final stairs = await r.exercises.create(
        name: 'Stairmaster',
        type: ExerciseType.cardio,
        cardioFields: const [
          CardioFieldSpec.preset(CardioPreset.level),
          CardioFieldSpec.preset(CardioPreset.calories),
          CardioFieldSpec.custom(
            name: 'Floors',
            unit: 'floors',
            step: 1,
            scope: CardioScope.session,
          ),
        ],
      );
      final level = (await r.cardioFields.fields(
        stairs.id,
      )).firstWhere((f) => f.preset == CardioPreset.level).id;
      final cardio = await r.entries.saveCardioDraft(
        exerciseId: stairs.id,
        data: CardioData.ofIntervals([
          for (final (m, l) in const [(1, 6.0), (2, 8.0), (10, 10.0)])
            CardioInterval(durationSeconds: m * 60, values: {level: l}),
        ]),
        performedAt: at(2026, 10, 11, 18),
      );
      await r.entries.finishDraft(cardio.entry.id);
      // Y7: "Upper" with Bench Press and Push-Up linked, then Plank; its
      // run started after every finished session (nothing done).
      final upper = await r.routines.create(
        name: 'Upper',
        exerciseIds: [bench.id, push.id, plank.id],
        linkedNext: {bench.id},
      );
      clock.advance(const Duration(minutes: 1));
      await r.runs.start(upper.id, at: ZonedInstant.fromDateTime(clock.now()));
      return {
        'upper': upper.id,
        'stairs': stairs.id,
        'stairsEntry': cardio.entry.id,
        'bench': bench.id,
        'benchEntry': last!,
        'push': push.id,
        'plank': plank.id,
        'weighted': weighted.id,
      };
    }))!;
    final c = await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: route(ids),
    );
    await settle(tester);
    return c;
  }

  Future<void> typeValue(WidgetTester t, Pattern label, String v) async {
    await t.tap(find.bySemanticsLabel(label));
    await settle(t);
    await t.enterText(find.byType(TextField).last, v);
    await t.tap(find.text(Strings.save));
    await settle(t);
  }

  final weightValue = RegExp(r'^Weight.*Tap to type');
  String bench(Map<String, String> ids) => Routes.exercise(ids['bench']!);

  final states = <(String, Route, Step)>[
    (
      'Log with a weight warning and Add anyway',
      bench,
      (t) async {
        await typeValue(t, weightValue, '620');
        expect(find.byType(WarningLine), findsOneWidget);
        expect(find.text(Strings.addAnyway), findsOneWidget);
      },
    ),
    (
      'Rest timer pop-up',
      bench,
      (t) async {
        await t.tap(find.bySemanticsLabel(RegExp(r'^Rest time .*Tap to type')));
        await settle(t);
        expect(find.byType(TypedTimeDialog), findsOneWidget);
      },
    ),
    (
      'Timed Log with the play button',
      (ids) => Routes.exercise(ids['plank']!),
      (t) async {
        expect(find.bySemanticsLabel(Strings.startStopwatch), findsOneWidget);
      },
    ),
    (
      'Timed and weighted Log',
      (ids) => Routes.exercise(ids['weighted']!),
      (t) async {
        expect(find.text(Strings.fieldTime), findsOneWidget);
      },
    ),
    (
      'Time goal pop-up',
      (ids) => Routes.exercise(ids['plank']!),
      (t) async {
        await t.tap(
          find.bySemanticsLabel(Strings.typeValue('${Strings.fieldTime} 1:00')),
        );
        await settle(t);
        expect(find.byType(TypedTimeDialog), findsOneWidget);
      },
    ),
    (
      'New exercise with Count Time',
      (_) => Routes.exercises,
      (t) async {
        await t.tap(find.byTooltip(Strings.newExercise));
        await settle(t);
        await t.tap(find.text(Strings.countTime));
        await settle(t);
        expect(find.text(Strings.useWeight), findsOneWidget);
      },
    ),
    (
      'Edit exercise, Count locked',
      (ids) => Routes.editExercise(ids['bench']!),
      (t) async {
        expect(find.text(Strings.countLockedHint), findsOneWidget);
      },
    ),
    (
      'Edit exercise, weight just turned on',
      (ids) => Routes.editExercise(ids['push']!),
      (t) async {
        await t.tap(find.byType(AppSwitch));
        await settle(t);
        expect(
          find.text(Strings.useWeightJustOnHint(WeightUnit.kg)),
          findsOneWidget,
        );
      },
    ),
    (
      'Cardio Log with intervals',
      (ids) => Routes.exercise(ids['stairs']!),
      (t) async {
        await t.tap(find.text(Strings.addInterval));
        await settle(t);
        await t.tap(find.bySemanticsLabel(Strings.editInterval(1)));
        await settle(t);
        expect(find.text(Strings.saveInterval(1)), findsOneWidget);
      },
    ),
    (
      'Whole session sheet',
      (ids) => Routes.exercise(ids['stairs']!),
      (t) async {
        await t.tap(find.text(Strings.addInterval));
        await settle(t);
        await t.tap(find.text(Strings.finishSession));
        await settle(t);
        expect(find.text(Strings.saveSession), findsOneWidget);
      },
    ),
    (
      'Cardio History with the intervals open',
      (ids) => Routes.exercise(ids['stairs']!),
      (t) async {
        await t.tap(find.text(Strings.tabHistory));
        await settle(t);
        await t.tap(find.bySemanticsLabel(Strings.intervalsRowLabel(3)));
        await settle(t);
        expect(find.text('01:00 · Level 6'), findsOneWidget);
      },
    ),
    (
      'Edit cardio session with intervals',
      (ids) => Routes.editEntry(ids['stairsEntry']!),
      (t) async {
        expect(find.text(Strings.addIntervalRow), findsOneWidget);
      },
    ),
    (
      'Custom field, How it counts',
      (ids) => Routes.editCardio(ids['stairs']!),
      (t) async {
        await t.tap(find.bySemanticsLabel(Strings.editCustomField('Floors')));
        await settle(t);
        expect(find.text(Strings.howItCounts), findsOneWidget);
      },
    ),
    (
      'Edit routine with a superset',
      (ids) => Routes.editRoutine(ids['upper']!),
      (t) async {
        expect(find.text(Strings.supersetLabel.toUpperCase()), findsOneWidget);
      },
    ),
    (
      'Routine run with a superset',
      (_) => Routes.routineRun,
      (t) async {
        expect(find.text(Strings.supersetNextUp.toUpperCase()), findsOneWidget);
      },
    ),
    (
      'Superset Log after a round 1 set',
      (ids) => Routes.supersetLog([ids['bench']!, ids['push']!]),
      (t) async {
        await t.tap(find.text(Strings.addSet).hitTestable());
        await settle(t);
        expect(find.text(Strings.upNext), findsOneWidget);
      },
    ),
    (
      'Body weight warning and Save anyway',
      (_) => Routes.toolsWeight,
      (t) async {
        await typeValue(t, weightValue, '715');
        expect(find.text(Strings.saveAnyway), findsOneWidget);
      },
    ),
    (
      'Edit session warning',
      (ids) => Routes.editEntry(ids['benchEntry']!),
      (t) async {
        await t.enterText(
          find.bySemanticsLabel(Strings.weightForSet(1)),
          '600',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await settle(t);
        expect(find.byType(WarningLine), findsOneWidget);
      },
    ),
  ];

  for (final theme in ThemeId.values) {
    for (final mode in [ModeSetting.dark, ModeSetting.light]) {
      final look = '${theme.name} ${mode.name}';
      for (final (name, route, step) in states) {
        testWidgets('$name meets the a11y guidelines ($look)', (tester) async {
          final handle = tester.ensureSemantics();
          final c = await open(tester, route, theme: theme, mode: mode);
          await step(tester);
          await expectGuidelines(tester);
          c.read(restTimerProvider.notifier).reset();
          handle.dispose();
        });
      }
    }
  }
}
