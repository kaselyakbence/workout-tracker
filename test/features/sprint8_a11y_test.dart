import 'package:flutter/material.dart' hide Route;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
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
      return {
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
