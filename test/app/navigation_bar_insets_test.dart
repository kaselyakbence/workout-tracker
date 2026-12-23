import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/ads/banner_placement.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/ads.dart';
import 'package:workoutlog/domain/hold.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/hold/hold_controller.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';
import 'package:workoutlog/shared/widgets/app_button.dart';
import 'package:workoutlog/shared/widgets/app_fab.dart';

import '../features/history_test.dart' show finished;
import '../features/home_test.dart' show seedSampleWorkout;
import '../helpers/categories.dart';
import '../helpers/fake_ads_gateway.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// LAYOUT-1, LAYOUT-2 (TEST_NOTES 5 and 6): Android reports the 3-button
/// navigation bar as a 48 dp bottom inset (gesture navigation: a small
/// one; 0 here). Nothing tappable or scrollable may end under it: lists
/// stop at the safe area, bottom bars sit above it, and a FAB sits 28 dp
/// above it.
void main() {
  const height = 844.0;

  late Map<String, String> ids;

  Future<TestRepos> seed(
    WidgetTester tester, {
    RunSeed run = RunSeed.benchDone,
  }) async {
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    ids = (await tester.runAsync(() async {
      await seedSampleWorkout(r);
      final chest = await r.categories.create('Chest');
      final bench = await r.exercises.create(
        name: 'Bench Press',
        categoryId: chest.id,
      );
      final entry = await finished(r, bench, at(2026, 10, 10, 16, 30, 120), [
        for (var i = 0; i < 5; i++) const SetData(reps: 8, weightKg: 40),
      ]);
      final many = <String>[bench.id];
      for (var i = 1; i <= 12; i++) {
        many.add(
          (await r.exercises.create(
            name: 'Exercise ${i.toString().padLeft(2)}',
          )).id,
        );
        await r.categories.create('Category $i');
      }
      // Sprint 2 (S8): long routines and an active run of one of them.
      for (var k = 1; k <= 8; k++) {
        await r.routines.create(name: 'Routine $k', exerciseIds: many);
      }
      final routine = (await r.routines.watchAll().first).first;
      if (run == RunSeed.benchDone) {
        // Bench Press was finished (at the clock's 17:00) after this start,
        // so it counts as done in the run.
        await r.runs.start(routine.id, at: at(2026, 10, 12, 14, 0, 120));
      } else {
        // Started after every finished entry: nothing done yet.
        clock.advance(const Duration(minutes: 1));
        await r.runs.start(
          routine.id,
          at: ZonedInstant.fromDateTime(clock.now()),
        );
      }
      if (run == RunSeed.inProgress) {
        // A set in progress for a run exercise: Finish workout, not
        // Discard (ROUT-17).
        await r.entries.addDraftSet(
          exerciseId: bench.id,
          set: const SetData(reps: 8, weightKg: 40),
          performedAt: ZonedInstant.fromDateTime(clock.now()),
        );
      }
      final hidden = await r.exercises.create(name: 'Dips');
      await r.exercises.setHidden(hidden.id, hidden: true);
      final body = await r.body.add(
        BodyMeasurementInput(
          measuredAt: at(2026, 10, 1, 8, 0, 120),
          weightKg: 80,
        ),
      );
      // Sprint 3 (T8): a cardio activity with a finished session and
      // enough activities to fill the Cardio list.
      final stairs = await r.exercises.create(
        name: 'Stairmaster',
        type: ExerciseType.cardio,
        cardioFields: const [
          CardioFieldSpec.preset(CardioPreset.level),
          CardioFieldSpec.preset(CardioPreset.calories),
          CardioFieldSpec.preset(CardioPreset.distance),
          CardioFieldSpec.custom(name: 'Floors', unit: 'floors', step: 1),
        ],
      );
      final cardioDraft = await r.entries.saveCardioDraft(
        exerciseId: stairs.id,
        data: const CardioData(durationSeconds: 1500),
        performedAt: at(2026, 10, 11, 16, 5, 120),
      );
      await r.entries.finishDraft(cardioDraft.entry.id);
      if (run == RunSeed.cardioInRun) {
        // The activity added to today's run: its page has the run strip.
        await r.runs.add(stairs.id);
      }
      for (var i = 1; i <= 10; i++) {
        await r.exercises.create(
          name: 'Cardio ${i.toString().padLeft(2)}',
          type: ExerciseType.cardio,
        );
      }
      final completion = await r.completions.add(
        routineId: routine.id,
        routineName: 'Finished day',
        startedAtMillis: at(2026, 10, 11, 9, 0).utcMillis,
        finishedAt: at(2026, 10, 11, 10, 0),
      );
      return {
        'bench': bench.id,
        'second': many[1],
        'entry': entry,
        'body': body.id,
        'routine': routine.id,
        'cardio': stairs.id,
        'cardioEntry': cardioDraft.entry.id,
        'finished': completion.id,
      };
    }))!;
    return r;
  }

  Future<void> open(
    WidgetTester tester,
    String Function(Map<String, String> ids) route,
    double inset, {
    RunSeed run = RunSeed.benchDone,
    int? banner,
  }) async {
    tester.view.physicalSize = const Size(390 * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    final padding = FakeViewPadding(top: 24 * 3, bottom: inset * 3);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);
    final r = await seed(tester, run: run);
    await pumpApp(
      tester,
      db: r.db,
      clock: r.clock,
      location: route(ids),
      ads: banner == null
          ? null
          : FakeAdsGateway(
              banners: [
                BannerReady(heightDp: banner, creative: AdCreative.first),
              ],
            ),
    );
    await settle(tester);
  }

  /// Vertical lists end at the safe area (their content scrolls inside).
  void expectListsAboveBar(WidgetTester tester, double inset, String why) {
    final lists = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    for (final element in lists.evaluate()) {
      final bottom = tester.getRect(find.byWidget(element.widget)).bottom;
      expect(bottom, lessThanOrEqualTo(height - inset + 0.01), reason: why);
    }
  }

  /// Buttons outside a list (bottom bars) are fully above the bar.
  void expectFixedButtonsAboveBar(
    WidgetTester tester,
    double inset,
    String why,
  ) {
    final fixed = find
        .byWidgetPredicate((w) => w is AppButton)
        .evaluate()
        .where((e) => e.findAncestorWidgetOfExactType<Scrollable>() == null);
    for (final e in fixed) {
      final bottom = tester.getRect(find.byWidget(e.widget)).bottom;
      expect(bottom, lessThanOrEqualTo(height - inset + 0.01), reason: why);
    }
  }

  // Sprint 5 (ADS-6, ADS-9): with the banner, everything ends above the
  // slot instead (the tall 90 dp banner over 3-button navigation). Sprint 7
  // (ADS-19): the navigator ends right on the ad; a bottom-action screen's
  // 24 dp gap sits inside that edge too.
  for (final (viewInset, int? banner) in const [
    (48.0, null),
    (0.0, null),
    (48.0, 90),
  ]) {
    final inset = viewInset + (banner ?? 0);
    final nav =
        (viewInset > 0 ? '3-button navigation' : 'no inset') +
        (banner == null ? '' : ', $banner dp banner');

    testWidgets('Exercises: + sits 28 dp above the safe area ($nav)', (
      tester,
    ) async {
      await open(tester, (_) => Routes.exercises, viewInset, banner: banner);
      final fab = tester.getRect(find.byType(AppFab));
      expect(fab.bottom, moreOrLessEquals(height - inset - 28));
      expectListsAboveBar(tester, inset, 'Exercises list');
    });

    for (final (name, String Function(Map<String, String>) route) in [
      ('Cardio', (_) => Routes.cardio),
      ('Routines', (_) => Routes.routines),
      ('Routine', (ids) => Routes.routine(ids['routine']!)),
    ]) {
      testWidgets('$name: the button sits 28 dp above the safe area ($nav)', (
        tester,
      ) async {
        await open(tester, route, viewInset, banner: banner);
        final fab = tester.getRect(find.byType(FloatingActionButton));
        expect(fab.bottom, moreOrLessEquals(height - inset - 28));
        expectListsAboveBar(tester, inset, name);
      });
    }

    testWidgets('Exercise picker sheet: its buttons sit above the bar '
        '($nav)', (tester) async {
      await open(
        tester,
        (ids) => Routes.editRoutine(ids['routine']!),
        viewInset,
        banner: banner,
      );
      final add = find.text(Strings.addExercises, skipOffstage: false);
      // Sprint 8 (Y7): the link gaps make the 13-item list longer than
      // the cache area, so the button is built only once scrolled to.
      await tester.scrollUntilVisible(
        add,
        300,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(add);
      await settle(tester);
      await tester.tap(add);
      await settle(tester);
      expectFixedButtonsAboveBar(tester, inset, 'picker');
      expectListsAboveBar(tester, inset, 'picker');
    });

    testWidgets('New cardio activity and Custom field sheets: Save sits '
        'above the bar ($nav)', (tester) async {
      await open(tester, (_) => Routes.cardio, viewInset, banner: banner);
      await tester.tap(find.byType(AppFab));
      await settle(tester);
      double saveBottom() => tester
          .getRect(find.widgetWithText(AppButton, Strings.save).last)
          .bottom;
      expect(saveBottom(), lessThanOrEqualTo(height - inset - 28 + 0.01));
      await tester.tap(find.text(Strings.addCustomField));
      await settle(tester);
      expect(find.text(Strings.customFieldTitle), findsOneWidget);
      // Since Y6 (How it counts) the sheet scrolls to its buttons here.
      await tester.ensureVisible(
        find.widgetWithText(AppButton, Strings.save).last,
      );
      await tester.pumpAndSettle();
      expect(saveBottom(), lessThanOrEqualTo(height - inset - 28 + 0.01));
    });

    testWidgets('Exercises: category filter sheet: its last row scrolls '
        'above the bar ($nav)', (tester) async {
      await open(tester, (_) => Routes.exercises, viewInset, banner: banner);
      await openCategoryFilter(tester);
      final sheet = find.byType(AppBottomSheet);
      expect(sheet, findsOneWidget);
      expectFixedButtonsAboveBar(tester, inset, 'filter sheet');
      // Thirteen categories and All do not fit: scroll to the end.
      await tester.drag(
        find.descendant(of: sheet, matching: find.byType(Scrollable)).first,
        const Offset(0, -3000),
      );
      await tester.pumpAndSettle();
      final rows = find.descendant(of: sheet, matching: find.byType(InkWell));
      expect(rows, findsAtLeastNWidgets(2));
      final last = rows
          .evaluate()
          .map((e) => tester.getRect(find.byWidget(e.widget)))
          .reduce((a, b) => a.bottom > b.bottom ? a : b);
      expect(
        last.bottom,
        lessThanOrEqualTo(height - inset + 0.01),
        reason: 'the last row ends above the bar',
      );
      expect(last.top, lessThan(height - inset - 40), reason: 'on screen');
    });

    testWidgets('Home has no + button and its list ends above the bar '
        '($nav)', (tester) async {
      await open(tester, (_) => Routes.home, viewInset, banner: banner);
      // The shared + is faded out and inert on Home (NAV-24).
      expect(find.byType(AppFab).hitTestable(), findsNothing);
      expectListsAboveBar(tester, inset, 'Home');
    });

    for (final (name, String location) in [
      ('Settings: Categories', Routes.settingsCategories),
      ('Settings', Routes.settings),
      ('Hidden items', Routes.settingsHidden),
      ('Tools', Routes.tools),
      ('Calendar', Routes.toolsCalendar),
      ('Statistics', Routes.toolsStatistics),
      ('Records', Routes.toolsRecords),
      (
        'History (all) for one day',
        Routes.toolsHistoryRange(
          LocalDate(2026, 10, 12),
          LocalDate(2026, 10, 12),
        ),
      ),
    ]) {
      testWidgets('$name: lists end above the bar ($nav)', (tester) async {
        await open(tester, (_) => location, viewInset, banner: banner);
        expectListsAboveBar(tester, inset, name);
        expectFixedButtonsAboveBar(tester, inset, name);
      });
    }

    // TIME-6 (sprint 8): the stopwatch has no banner, so Stop and the
    // result view's Discard end above the navigation bar alone.
    for (final stopped in [false, true]) {
      final state = stopped ? 'result view' : 'running';
      testWidgets('Stopwatch ($state): its buttons sit above the bar ($nav)', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(390 * 3, height * 3);
        tester.view.devicePixelRatio = 3;
        final padding = FakeViewPadding(top: 24 * 3, bottom: viewInset * 3);
        tester.view.padding = padding;
        tester.view.viewPadding = padding;
        addTearDown(tester.view.reset);
        final r = await seed(tester);
        final start = r.clock.now().millisecondsSinceEpoch - 32000;
        await tester.runAsync(
          () => r.install.setRunningHold(
            Hold(
              exerciseId: ids['bench']!,
              startedAtMillis: start,
              goalSeconds: 60,
              setNumber: 1,
              stoppedAtMillis: stopped ? start + 28000 : null,
            ).encode(),
          ),
        );
        final container = await pumpApp(
          tester,
          db: r.db,
          clock: r.clock,
          location: Routes.stopwatch,
          ads: banner == null
              ? null
              : FakeAdsGateway(
                  banners: [
                    BannerReady(heightDp: banner, creative: AdCreative.first),
                  ],
                ),
        );
        await settle(tester);
        expect(find.byKey(const ValueKey('bannerSlot')), findsNothing);
        final last = find.text(stopped ? Strings.discard : Strings.stop);
        expect(last, findsOneWidget);
        expect(
          tester.getRect(last).bottom,
          lessThanOrEqualTo(height - viewInset + 0.01),
        );
        container.read(holdProvider.notifier).discard();
        await settle(tester);
      });
    }

    for (final (
          name,
          String Function(Map<String, String>) route,
          String? shows,
          RunSeed run,
        )
        in [
          (
            'Log (Finish exercise)',
            (ids) => Routes.exercise(ids['bench']!),
            null,
            RunSeed.benchDone,
          ),
          (
            'Log from a run (strip)',
            (ids) => Routes.exerciseInRun(ids['bench']!),
            null,
            RunSeed.benchDone,
          ),
          // Bench Press done in the run (ROUT-17).
          (
            'Routine run (Finish workout)',
            (_) => Routes.routineRun,
            Strings.finishWorkout,
            RunSeed.benchDone,
          ),
          // Nothing done or in progress.
          (
            'Routine run (Discard workout)',
            (_) => Routes.routineRun,
            Strings.discardWorkout,
            RunSeed.fresh,
          ),
          // Nothing done, one set in progress.
          (
            'Routine run (Finish workout, a set in progress)',
            (_) => Routes.routineRun,
            Strings.finishWorkout,
            RunSeed.inProgress,
          ),
          (
            'Cardio activity (Finish session, date/time)',
            (ids) => Routes.cardioActivity(ids['cardio']!),
            Strings.finishSession,
            RunSeed.benchDone,
          ),
          (
            'Cardio activity from a run (strip, Finish session)',
            (ids) => Routes.exerciseInRun(ids['cardio']!),
            Strings.finishSession,
            RunSeed.cardioInRun,
          ),
          (
            'Edit cardio activity',
            (ids) => Routes.editCardio(ids['cardio']!),
            Strings.hideActivity,
            RunSeed.benchDone,
          ),
          (
            'Edit session (cardio)',
            (ids) => Routes.editEntry(ids['cardioEntry']!),
            Strings.deleteSession,
            RunSeed.benchDone,
          ),
          (
            'Edit routine',
            (ids) => Routes.editRoutine(ids['routine']!),
            null,
            RunSeed.benchDone,
          ),
          // Sprint 8 (Y7): a superset's combined Log (SSET-4).
          (
            'Superset Log (Finish superset)',
            (ids) => Routes.supersetLog([ids['bench']!, ids['second']!]),
            Strings.finishSuperset,
            RunSeed.fresh,
          ),
          // Sprint 9 (Z1): the rating page (RATE-4).
          (
            'Rating page (Skip)',
            (ids) => Routes.rateRoutine(ids['finished']!),
            Strings.skip,
            RunSeed.fresh,
          ),
          // Z2: the Finished Routine page (RATE-8).
          (
            'Finished routine',
            (ids) => Routes.finishedRoutine(ids['finished']!),
            null,
            RunSeed.fresh,
          ),
          (
            'Weight (Save entry)',
            (_) => Routes.toolsWeight,
            null,
            RunSeed.benchDone,
          ),
          (
            'Edit exercise',
            (ids) => Routes.editExercise(ids['bench']!),
            null,
            RunSeed.benchDone,
          ),
          (
            'Edit session',
            (ids) => Routes.editEntry(ids['entry']!),
            null,
            RunSeed.benchDone,
          ),
          (
            'Edit weight entry',
            (ids) => Routes.editMeasurement(ids['body']!),
            null,
            RunSeed.benchDone,
          ),
          (
            'Load presets (Review)',
            (_) => Routes.loadPresets,
            'Review',
            RunSeed.benchDone,
          ),
          (
            'Choose presets (Add N items)',
            (_) => Routes.firstRunPresets,
            null,
            RunSeed.benchDone,
          ),
          (
            'First run: Welcome',
            (_) => Routes.firstRun,
            'Get started',
            RunSeed.benchDone,
          ),
          (
            'First run: Pick your look',
            (_) => Routes.firstRunLook,
            'Continue',
            RunSeed.benchDone,
          ),
          (
            'First run: Units',
            (_) => Routes.firstRunUnits,
            'Continue',
            RunSeed.benchDone,
          ),
          (
            'First run: Start',
            (_) => Routes.firstRunStart,
            null,
            RunSeed.benchDone,
          ),
        ]) {
      testWidgets('$name: the bottom bar sits above the bar ($nav)', (
        tester,
      ) async {
        await open(tester, route, viewInset, banner: banner, run: run);
        // The first-run flow never shows the banner (ADS-12).
        final slot = BannerPlacement.showsBanner(Uri.parse(route(ids)).path);
        final edge = slot ? inset : viewInset;
        expect(
          find.byKey(const ValueKey('bannerSlot')),
          banner != null && slot ? findsOneWidget : findsNothing,
        );
        if (shows != null) {
          final button = find.widgetWithText(AppButton, shows);
          expect(button, findsOneWidget);
          expect(
            tester.getRect(button).bottom,
            lessThanOrEqualTo(height - edge + 0.01),
            reason: name,
          );
        }
        expectFixedButtonsAboveBar(tester, edge, name);
        expectListsAboveBar(tester, edge, name);
      });
    }
  }
}

/// The state of the seeded routine run.
enum RunSeed {
  /// Started at 14:00, before Bench Press was finished: Bench is done.
  benchDone,

  /// Started after every finished entry: nothing done (Discard workout).
  fresh,

  /// [fresh], with a draft set for Bench Press (Finish workout).
  inProgress,

  /// [benchDone], with the cardio activity added to the run (CARDIO-12).
  cardioInRun,
}
