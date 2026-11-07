import 'package:flutter/material.dart' hide Route;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/appearance.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';
import 'package:workoutlog/features/records/new_record_sheet.dart';
import 'package:workoutlog/features/records/record_details_sheet.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_clock.dart';
import '../helpers/fake_timer_notifier.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;
import 'streak_reminders_test.dart' show tapSaver;
import 'streak_test.dart' show seedStreak;

typedef Step = Future<void> Function(WidgetTester tester);
typedef Route = String Function(Map<String, String> ids);

/// Phase X5: TalkBack, targets and contrast on what sprint 7 added so far
/// (the Records tile, the Records screen with its chips, cards and NEW
/// tag, the details sheet) and, since X7, the reminders card, in each of
/// the eight palettes.
void main() {
  Future<void> expectGuidelines(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
  }

  SetData kg(int reps, double w) => SetData(reps: reps, weightKg: w);

  /// Bench Press and Squat with a record each; [empty] leaves the
  /// database empty; [run] adds a running routine (Bench Press, Squat)
  /// whose Bench Press is done, so its card shows the pencil (RUN-13).
  Future<ProviderContainer> open(
    WidgetTester tester,
    Route route, {
    required ThemeId theme,
    required ModeSetting mode,
    bool empty = false,
    bool run = false,
  }) async {
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final ids = (await tester.runAsync(() async {
      await r.settings.setThemeId(theme);
      await r.settings.setMode(mode);
      await r.settings.setWeightUnit(WeightUnit.kg);
      await r.seeAllHints();
      if (empty) return <String, String>{};
      final bench = await r.exercises.create(name: 'Bench Press');
      await finished(r, bench, at(2026, 9, 27, 16), [kg(8, 60)]);
      await finished(r, bench, at(2026, 10, 11, 16), [kg(8, 62.5)]);
      final squat = await r.exercises.create(name: 'Squat');
      await finished(r, squat, at(2026, 9, 1, 16), [kg(5, 95)]);
      await finished(r, squat, at(2026, 9, 22, 16), [kg(5, 100)]);
      if (run) {
        final push = await r.routines.create(
          name: 'Push day',
          exerciseIds: [bench.id, squat.id],
        );
        await r.runs.start(push.id, at: at(2026, 10, 12, 12));
        await finished(r, bench, at(2026, 10, 12, 13), [kg(8, 62.5)]);
      }
      return {'bench': bench.id, 'squat': squat.id};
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

  String bench(Map<String, String> ids) => Routes.exercise(ids['bench']!);

  final states = <(String, Route, Step, {bool empty, bool run})>[
    (
      'Tools with Records',
      (_) => Routes.tools,
      (t) async {},
      empty: false,
      run: false,
    ),
    (
      'Records screen',
      (_) => Routes.toolsRecords,
      (t) async {},
      empty: false,
      run: false,
    ),
    (
      'Records details sheet',
      (_) => Routes.toolsRecords,
      (t) async {
        await t.tap(find.text('Bench Press'));
        await settle(t);
        expect(find.byType(RecordDetailsSheet), findsOneWidget);
      },
      empty: false,
      run: false,
    ),
    // Review round (after X5): the X3 and X4 states had no a11y check.
    (
      'Records search with no match',
      (_) => Routes.toolsRecords,
      (t) async {
        await t.enterText(find.byType(TextField), 'zzz');
        await settle(t);
        expect(find.text(Strings.recordsNoMatch), findsOneWidget);
      },
      empty: false,
      run: false,
    ),
    (
      'Records empty',
      (_) => Routes.toolsRecords,
      (t) async {},
      empty: true,
      run: false,
    ),
    (
      'History with the record strip and mark',
      bench,
      (t) async {
        await t.tap(find.text(Strings.tabHistory));
        await settle(t);
        expect(find.text(Strings.recordMark), findsWidgets);
      },
      empty: false,
      run: false,
    ),
    (
      'New-record sheet',
      bench,
      (t) async {
        await t.tap(find.bySemanticsLabel(Strings.increaseWeight));
        await t.pump();
        await t.tap(find.text(Strings.addSet));
        await settle(t);
        await t.tap(find.text(Strings.finishExercise));
        await settle(t);
        expect(find.byType(NewRecordSheet), findsOneWidget);
      },
      empty: false,
      run: false,
    ),
    (
      'Routine run with a done exercise (pencil)',
      (_) => Routes.routineRun,
      (t) async {
        expect(
          find.bySemanticsLabel(Strings.reopenNamed('Bench Press')),
          findsOneWidget,
        );
      },
      empty: false,
      run: true,
    ),
  ];

  for (final theme in ThemeId.values) {
    for (final mode in [ModeSetting.dark, ModeSetting.light]) {
      final look = '${theme.name} ${mode.name}';
      for (final (name, route, step, :empty, :run) in states) {
        testWidgets('$name meets the a11y guidelines ($look)', (tester) async {
          final handle = tester.ensureSemantics();
          final c = await open(
            tester,
            route,
            theme: theme,
            mode: mode,
            empty: empty,
            run: run,
          );
          await step(tester);
          await expectGuidelines(tester);
          c.read(restTimerProvider.notifier).reset();
          handle.dispose();
        });
      }
    }
  }

  // Phase X7: the reminders switch, its question and the refused notice
  // (REM-2, REM-7, boards 110 to 112) in each of the eight palettes.
  final reminderStates = <(String, Step)>[
    ('Reminders card', (t) async {}),
    (
      'Reminders question',
      (t) async {
        await tapSaver(t);
        expect(find.text(Strings.allowRemindersTitle), findsOneWidget);
      },
    ),
    (
      'Reminders refused notice',
      (t) async {
        await tapSaver(t);
        await t.tap(find.text(Strings.continueLabel));
        await settle(t);
        expect(find.text(Strings.notificationsOffNotice), findsOneWidget);
      },
    ),
  ];
  for (final theme in ThemeId.values) {
    for (final mode in [ModeSetting.dark, ModeSetting.light]) {
      final look = '${theme.name} ${mode.name}';
      for (final (name, step) in reminderStates) {
        testWidgets('$name meets the a11y guidelines ($look)', (tester) async {
          final handle = tester.ensureSemantics();
          final clock = FakeClock(DateTime(2026, 10, 12, 17));
          final r = TestRepos.over(openTestDb(), clock);
          await tester.runAsync(() async {
            await r.settings.setThemeId(theme);
            await r.settings.setMode(mode);
            await seedStreak(r);
          });
          await pumpApp(
            tester,
            db: r.db,
            clock: clock,
            location: Routes.settings,
            notifier: FakeTimerNotifier(grantNotifications: false),
          );
          await settle(tester);
          await reveal(tester, find.text(Strings.streakSaver));
          expect(find.bySemanticsLabel(Strings.streakSaver), findsOneWidget);
          await step(tester);
          await expectGuidelines(tester);
          handle.dispose();
        });
      }
    }
  }

  testWidgets('a Records card is one button with its name, line and date', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(
      tester,
      (_) => Routes.toolsRecords,
      theme: ThemeId.cobalt,
      mode: ModeSetting.dark,
    );
    expect(
      find.bySemanticsLabel(
        Strings.recordCardLabel(
          'Bench Press',
          Strings.recordCardLine('Heaviest', '62.5 kg × 8'),
          '11 Oct',
          isNew: true,
        ),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}
