import 'package:flutter/material.dart' show FloatingActionButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/hints.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/theme_preference.dart';

import '../domain/backup_test.dart' show fixture;
import '../helpers/a11y.dart';
import '../helpers/fake_backup_files.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// Accessibility guidelines on every implemented screen, dark and light:
/// tap targets at least 44 x 44 (DESIGN_TOKENS; the iOS guideline uses 44),
/// every tap target labelled, and text contrast.
void main() {
  Future<Map<String, String>> seed(TestRepos r) async {
    final chest = await r.categories.create('Chest');
    final bench = await r.exercises.create(
      name: 'Bench Press',
      categoryId: chest.id,
    );
    await r.exercises.create(name: 'Pull-up', type: ExerciseType.repsOnly);
    final hidden = await r.exercises.create(name: 'Dips');
    await r.exercises.setHidden(hidden.id, hidden: true);
    final draft = await r.entries.addDraftSet(
      exerciseId: bench.id,
      set: SetData(
        reps: 8,
        weightKg: UnitConverter.displayToKg(88, WeightUnit.lb),
      ),
      performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 16)),
    );
    final squat = await r.exercises.create(name: 'Squat');
    final squatDraft = await r.entries.addDraftSet(
      exerciseId: squat.id,
      set: const SetData(reps: 5, weightKg: 100),
      performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 1, 8)),
    );
    await r.entries.finishDraft(squatDraft.entry.id);
    final body = await r.body.add(
      BodyMeasurementInput(
        measuredAt: ZonedInstant.fromDateTime(DateTime(2026, 9, 1, 8)),
        weightKg: 80,
        bodyFatPercent: 15,
      ),
    );
    await r.body.add(
      BodyMeasurementInput(
        measuredAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 1, 8)),
        weightKg: 79.5,
        bodyFatPercent: 14.5,
      ),
    );
    await r.settings.setWeightUnit(WeightUnit.lb);
    // Sprint 2 (S8): a routine with a hidden exercise and a run of it with
    // a skipped item.
    final pullUp = (await r.exercises.watchSummaries().first)
        .firstWhere((s) => s.exercise.name == 'Pull-up')
        .exercise;
    final routine = await r.routines.create(
      name: 'Push day',
      exerciseIds: [bench.id, squat.id, pullUp.id, hidden.id],
    );
    final run = await r.runs.start(
      routine.id,
      at: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 15)),
    );
    await r.runs.setSkipped(run.items[2].id, skipped: true);
    // Sprint 3 (T8): a cardio activity with a finished session.
    final stairs = await r.exercises.create(
      name: 'Stairmaster',
      type: ExerciseType.cardio,
      cardioFields: const [
        CardioFieldSpec.preset(CardioPreset.level),
        CardioFieldSpec.preset(CardioPreset.calories),
        CardioFieldSpec.custom(name: 'Floors', unit: 'floors', step: 1),
      ],
    );
    final level = (await r.cardioFields.fields(stairs.id)).first;
    final cardio = await r.entries.saveCardioDraft(
      exerciseId: stairs.id,
      data: CardioData(durationSeconds: 1500, values: {level.id: 8}),
      performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 11, 18)),
    );
    await r.entries.finishDraft(cardio.entry.id);
    final bike = await r.exercises.create(
      name: 'Bike',
      type: ExerciseType.cardio,
    );
    await r.exercises.setHidden(bike.id, hidden: true);
    return {
      'cardio': stairs.id,
      'cardioEntry': cardio.entry.id,
      'routine': routine.id,
      'body': body.id,
      'bench': bench.id,
      'draft': draft.entry.id,
      'squat': squat.id,
      'entry': squatDraft.entry.id,
    };
  }

  for (final theme in [ThemePreference.dark, ThemePreference.light]) {
    for (final (name, route, tab)
        in <(String, String Function(Map<String, String>), String?)>[
          ('Exercises', (ids) => Routes.exercises, null),
          ('Settings: Categories', (ids) => Routes.settingsCategories, null),
          ('Settings', (ids) => Routes.settings, null),
          ('Hidden items', (ids) => Routes.settingsHidden, null),
          ('Log', (ids) => Routes.exercise(ids['bench']!), null),
          // Sprint 4 (wireframe 57, FIX-33): opened with the set's pencil.
          (
            'Log editing a set',
            (ids) => Routes.exercise(ids['bench']!),
            Strings.editSet(1),
          ),
          ('Edit exercise', (ids) => Routes.editExercise(ids['bench']!), null),
          (
            'History',
            (ids) => Routes.exercise(ids['squat']!),
            Strings.tabHistory,
          ),
          (
            'History empty',
            (ids) => Routes.exercise(ids['bench']!),
            Strings.tabHistory,
          ),
          ('Graph', (ids) => Routes.exercise(ids['squat']!), Strings.tabGraph),
          (
            'Graph empty',
            (ids) => Routes.exercise(ids['bench']!),
            Strings.tabGraph,
          ),
          ('Edit session', (ids) => Routes.editEntry(ids['entry']!), null),
          ('Home', (ids) => Routes.home, null),
          ('Tools', (ids) => Routes.tools, null),
          ('Import / Export', (ids) => Routes.tools, 'Never exported'),
          (
            'History (all)',
            (ids) => Routes.toolsHistoryRange(
              LocalDate(2026, 9, 1),
              LocalDate(2026, 10, 12),
            ),
            null,
          ),
          ('Calendar', (ids) => Routes.toolsCalendar, null),
          ('Statistics', (ids) => Routes.toolsStatistics, null),
          (
            'Statistics by category',
            (ids) => Routes.toolsStatistics,
            Strings.rankCategories,
          ),
          ('Weight log', (ids) => Routes.toolsWeight, null),
          ('Weight history', (ids) => Routes.toolsWeight, Strings.tabHistory),
          ('Weight graph', (ids) => Routes.toolsWeight, Strings.tabGraph),
          (
            'Edit weight entry',
            (ids) => Routes.editMeasurement(ids['body']!),
            null,
          ),
          (
            'Unfinished sheet',
            (ids) => Routes.home,
            Strings.draftBannerTitle('Bench Press'),
          ),
          ('Cardio', (ids) => Routes.cardio, null),
          (
            'Cardio activity',
            (ids) => Routes.cardioActivity(ids['cardio']!),
            null,
          ),
          (
            'Cardio history',
            (ids) => Routes.cardioActivity(ids['cardio']!),
            Strings.tabHistory,
          ),
          (
            'Cardio graph',
            (ids) => Routes.cardioActivity(ids['cardio']!),
            Strings.tabGraph,
          ),
          (
            'Edit cardio activity',
            (ids) => Routes.editCardio(ids['cardio']!),
            null,
          ),
          (
            'Edit session (cardio)',
            (ids) => Routes.editEntry(ids['cardioEntry']!),
            null,
          ),
          ('Routines', (ids) => Routes.routines, null),
          ('Routine', (ids) => Routes.routine(ids['routine']!), null),
          ('Edit routine', (ids) => Routes.editRoutine(ids['routine']!), null),
          (
            'Routine picker',
            (ids) => Routes.editRoutine(ids['routine']!),
            Strings.addExercises,
          ),
          ('Routine run', (ids) => Routes.routineRun, null),
          (
            'Add for today sheet',
            (ids) => Routes.routineRun,
            Strings.addForToday,
          ),
          (
            'Finish workout dialog',
            (ids) => Routes.routineRun,
            Strings.finishWorkout,
          ),
          (
            'Log from a run',
            (ids) => Routes.exerciseInRun(ids['squat']!),
            null,
          ),
        ]) {
      testWidgets('$name meets tap-target, label and contrast guidelines '
          '(${theme.name})', (tester) async {
        final handle = tester.ensureSemantics();
        useTallView(tester);
        final clock = FakeClock(DateTime(2026, 10, 12, 17));
        final r = TestRepos.over(openTestDb(), clock);
        final ids = (await tester.runAsync(() async {
          final ids = await seed(r);
          await r.settings.setTheme(theme);
          return ids;
        }))!;
        await pumpApp(tester, db: r.db, clock: clock, location: route(ids));
        await settle(tester);
        if (tab != null) {
          final byText = find.text(tab);
          await tester.tap(
            byText.evaluate().isEmpty ? find.bySemanticsLabel(tab) : byText,
          );
          await settle(tester);
        }

        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(activatableButtonGuideline));
        handle.dispose();
      });
    }
  }

  for (final theme in [ThemePreference.dark, ThemePreference.light]) {
    for (final (name, route, tab) in <(String, String, String?)>[
      ('History (all) empty', Routes.toolsHistory, null),
      ('Calendar empty', Routes.toolsCalendar, null),
      ('Statistics empty', Routes.toolsStatistics, null),
      ('Weight history empty', Routes.toolsWeight, Strings.tabHistory),
      ('Routines empty', Routes.routines, null),
      ('Cardio empty', Routes.cardio, null),
    ]) {
      testWidgets('$name meets tap-target, label and contrast guidelines '
          '(${theme.name})', (tester) async {
        final handle = tester.ensureSemantics();
        useTallView(tester);
        final clock = FakeClock(DateTime(2026, 10, 12, 17));
        final r = TestRepos.over(openTestDb(), clock);
        await tester.runAsync(() => r.settings.setTheme(theme));
        await pumpApp(tester, db: r.db, clock: clock, location: route);
        await settle(tester);
        if (tab != null) {
          await tester.tap(find.text(tab));
          await settle(tester);
        }
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(activatableButtonGuideline));
        handle.dispose();
      });
    }

    // Sprint 4 hints (H2, H4, H5, H6); H1 and H3 show on Log and Home above.
    for (final (name, unseen, onLog) in <(String, Hint?, bool)>[
      ('Log date hint', Hint.dateButton, true),
      ('Home swipe hint', Hint.swipe, false),
      ('Home streak hint', Hint.streak, false),
      ('Home backup hint', null, false),
    ]) {
      testWidgets('$name meets tap-target, label and contrast guidelines '
          '(${theme.name})', (tester) async {
        final handle = tester.ensureSemantics();
        useTallView(tester);
        final clock = FakeClock(DateTime(2026, 10, 12, 17));
        final r = TestRepos.over(openTestDb(), clock);
        final ids = (await tester.runAsync(() async {
          final ids = await seed(r);
          await r.settings.setTheme(theme);
          // Last week trained (a 1-week streak); first launch 30 days ago.
          final d = await r.entries.addDraftSet(
            exerciseId: ids['squat']!,
            set: const SetData(reps: 5, weightKg: 100),
            performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 8, 8)),
          );
          await r.entries.finishDraft(d.entry.id);
          await r.install.prepare(
            freshDatabase: false,
            nowMillis: DateTime(2026, 9, 12).millisecondsSinceEpoch,
            region: .of(null),
          );
          for (final h in Hint.values) {
            if (h != unseen) await r.install.markHintSeen(h);
          }
          return ids;
        }))!;
        await pumpApp(
          tester,
          db: r.db,
          clock: clock,
          location: onLog ? Routes.exercise(ids['bench']!) : Routes.home,
        );
        await settle(tester);
        expect(find.text(Strings.gotIt), findsOneWidget);
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(activatableButtonGuideline));
        handle.dispose();
      });
    }

    testWidgets('Home first run meets tap-target, label and contrast '
        'guidelines (${theme.name})', (tester) async {
      final handle = tester.ensureSemantics();
      useTallView(tester);
      final clock = FakeClock(DateTime(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      await tester.runAsync(() => r.settings.setTheme(theme));
      await pumpApp(tester, db: r.db, clock: clock, location: Routes.home);
      await settle(tester);
      expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(activatableButtonGuideline));
      handle.dispose();
    });
  }

  for (final theme in [ThemePreference.dark, ThemePreference.light]) {
    testWidgets('New cardio activity and Custom field sheets meet tap-target, '
        'label and contrast guidelines (${theme.name})', (tester) async {
      final handle = tester.ensureSemantics();
      useTallView(tester);
      final clock = FakeClock(DateTime(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      await tester.runAsync(() async {
        await seed(r);
        await r.settings.setTheme(theme);
      });
      await pumpApp(tester, db: r.db, clock: clock, location: Routes.cardio);
      await settle(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await settle(tester);
      await tester.tap(find.text('Level'));
      await settle(tester);
      for (var sheet = 0; sheet < 2; sheet++) {
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(activatableButtonGuideline));
        if (sheet == 0) {
          await tester.tap(find.text(Strings.addCustomField));
          await settle(tester);
        }
      }
      handle.dispose();
    });
  }

  for (final theme in [ThemePreference.dark, ThemePreference.light]) {
    testWidgets('Import preview meets tap-target, label and contrast '
        'guidelines (${theme.name})', (tester) async {
      final handle = tester.ensureSemantics();
      useTallView(tester);
      final clock = FakeClock(DateTime(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      await tester.runAsync(() => r.settings.setTheme(theme));
      await pumpApp(
        tester,
        db: r.db,
        clock: clock,
        files: FakeBackupFiles(toPick: fixture()),
        location: Routes.tools,
      );
      await settle(tester);
      await tester.tap(find.text('Never exported'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.chooseFile));
      await settle(tester);
      expect(find.text(Strings.importBackupTitle), findsOneWidget);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(activatableButtonGuideline));
      handle.dispose();
    });
  }
}
