import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workoutlog/app/app_drawer.dart';
import 'package:workoutlog/app/gestures/page_type.dart';
import 'package:workoutlog/app/gestures/swipe_detectors.dart';
import 'package:workoutlog/app/providers.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/tools/import_export/import_export_dialog.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';
import 'package:workoutlog/shared/widgets/pill_chip.dart';

import '../features/history_test.dart'
    show finished, openEdit, openHistory, field;
import '../features/tools_test.dart' show seedBody;
import '../helpers/categories.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// The swipe convention (NAV-10 to NAV-18, TEST_NOTES 16).

/// A hard right: an edge swipe from 4 dp off the left edge.
Future<void> hardRight(WidgetTester tester, {double y = 400}) async {
  await tester.dragFrom(Offset(4, y), const Offset(240, 0));
  await settle(tester);
}

/// A soft swipe in the content: [dx] < 0 is left (later), > 0 right.
Future<void> soft(WidgetTester tester, double dx, {double y = 400}) async {
  await tester.dragFrom(Offset(dx < 0 ? 330 : 60, y), Offset(dx, 0));
  await settle(tester);
}

String location(ProviderContainer c) => c.read(routerProvider).state.uri.path;

/// Walks the route tree with full paths.
Iterable<(String, RouteBase)> allRoutes(
  List<RouteBase> routes, [
  String parent = '',
]) sync* {
  for (final r in routes) {
    final path = r is GoRoute
        ? (r.path.startsWith('/')
              ? r.path
              : '${parent == '/' ? '' : parent}/${r.path}')
        : parent;
    yield (path, r);
    yield* allRoutes(r.routes, path);
  }
}

Future<({ProviderContainer c, TestRepos r, Map<String, String> ids})> openAt(
  WidgetTester tester,
  String Function(Map<String, String> ids) location, {
  Future<Map<String, String>> Function(TestRepos r)? seed,
  bool tall = true,
}) async {
  if (tall) useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final ids = (await tester.runAsync(
    () async => await seed?.call(r) ?? <String, String>{},
  ))!;
  final c = await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    location: location(ids),
  );
  await settle(tester);
  return (c: c, r: r, ids: ids);
}

Future<Map<String, String>> seedBench(TestRepos r) async {
  final bench = await r.exercises.create(name: 'Bench Press');
  final entry = await finished(r, bench, at(2026, 10, 10, 10, 0, 120), [
    const SetData(reps: 8, weightKg: 40),
  ]);
  await seedBody(r);
  final body = await r.body.watchAll().first;
  final stairs = await r.exercises.create(
    name: 'Stairmaster',
    type: ExerciseType.cardio,
    cardioFields: const [CardioFieldSpec.preset(CardioPreset.level)],
  );
  return {
    'exercise': bench.id,
    'entry': entry,
    'measurement': body.first.id,
    'cardio': stairs.id,
  };
}

/// [seedBench], plus a finished Stairmaster session on Sun 11 Oct 2026
/// (25:00, level 8) and a routine "Mixed" of Bench Press and Stairmaster.
Future<Map<String, String>> seedCardio(TestRepos r) async {
  final ids = await seedBench(r);
  final stairs = ids['cardio']!;
  final level = (await r.cardioFields.fields(stairs)).single;
  final d = await r.entries.saveCardioDraft(
    exerciseId: stairs,
    data: CardioData(durationSeconds: 1500, values: {level.id: 8}),
    performedAt: at(2026, 10, 11, 18, 5, 120),
  );
  await r.entries.finishDraft(d.entry.id);
  final routine = await r.routines.create(
    name: 'Mixed',
    exerciseIds: [ids['exercise']!, stairs],
  );
  return {...ids, 'cardioEntry': d.entry.id, 'routine': routine.id};
}

void main() {
  group('registry (NAV-17)', () {
    test('every route declares its page type', () {
      for (final (path, route) in allRoutes(appRoutes)) {
        expect(route, isA<AppRoute>(), reason: '$path declares no PageType');
      }
    });

    test('the main routes are the main pages, in drawer order', () {
      final mains = [
        for (final (path, route) in allRoutes(appRoutes))
          if (route is AppRoute && route.type == PageType.main) path,
      ];
      expect(mains, [for (final p in mainPages) p.route]);
      expect(mains, [
        Routes.home,
        Routes.exercises,
        Routes.cardio,
        Routes.routines,
        Routes.tools,
      ]);
    });

    test('Settings is a sub-screen, outside the loop (NAV-19, FIX-26)', () {
      final settings = [
        for (final (path, route) in allRoutes(appRoutes))
          if (path == Routes.settings) route,
      ];
      expect(settings, [
        isA<AppRoute>().having((r) => r.type, 'type', PageType.detail),
      ]);
    });

    testWidgets('the drawer lists them in the same order', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
      await tester.pumpAndSettle();
      double y(String label) => tester
          .getTopLeft(
            find.descendant(
              of: find.byType(AppDrawer),
              matching: find.text(label),
            ),
          )
          .dy;
      final ys = [
        for (final l in [
          Strings.navHome,
          Strings.navExercises,
          Strings.navCardio,
          Strings.navRoutines,
          Strings.navTools,
          Strings.navSettings,
        ])
          y(l),
      ];
      expect([...ys]..sort(), ys);
    });

    testWidgets('tabbed pages swipe their tabs; period pages their period', (
      tester,
    ) async {
      // A concrete location for every tabbed and period route. A new one
      // fails here until it is added (and checked) below.
      final locations = <String, String Function(Map<String, String>)>{
        '/exercises/:id': (ids) => Routes.exercise(ids['exercise']!),
        '/cardio/:id': (ids) => Routes.cardioActivity(ids['cardio']!),
        Routes.toolsWeight: (_) => Routes.toolsWeight,
        Routes.toolsHistory: (_) => Routes.toolsHistory,
        Routes.toolsCalendar: (_) => Routes.toolsCalendar,
        Routes.toolsStatistics: (_) => Routes.toolsStatistics,
      };
      final declared = {
        for (final (path, route) in allRoutes(appRoutes))
          if (route is AppRoute &&
              (route.type == PageType.tabbed || route.type == PageType.period))
            path: route.type,
      };
      expect(declared.keys.toSet(), locations.keys.toSet());

      final env = await openAt(tester, (_) => Routes.home, seed: seedBench);
      for (final MapEntry(key: path, value: type) in declared.entries) {
        unawaited(env.c.read(routerProvider).push(locations[path]!(env.ids)));
        await settle(tester);
        // AppScaffold asserts that the page matches its declared type.
        expect(tester.takeException(), isNull, reason: path);
        expect(
          find.byType(SwipeTabView),
          type == PageType.tabbed ? findsOneWidget : findsNothing,
          reason: path,
        );
        expect(
          find.byType(PeriodSwipeDetector),
          type == PageType.period ? findsOneWidget : findsNothing,
          reason: path,
        );
        env.c.read(routerProvider).pop();
        await settle(tester);
      }
    });
  });

  group('swipe thresholds (NAV-10)', () {
    test('distance or a fling in the same direction', () {
      expect(SwipeGestures.direction(80, 0), 1);
      expect(SwipeGestures.direction(-80, 0), -1);
      expect(SwipeGestures.direction(20, 0), 0);
      expect(SwipeGestures.direction(20, 900), 1);
      expect(SwipeGestures.direction(-20, -900), -1);
      expect(SwipeGestures.direction(20, -900), 0, reason: 'flung back');
    });
  });

  group('main pages (NAV-11)', () {
    testWidgets('soft swipes walk the drawer order, without wrapping', (
      tester,
    ) async {
      final c = await pumpApp(tester);
      // In the body: only the bodies slide (NAV-21).
      for (final route in [
        Routes.exercises,
        Routes.cardio,
        Routes.routines,
        Routes.tools,
        Routes.tools, // the last page: nothing further (NAV-19)
      ]) {
        await soft(tester, -260);
        expect(location(c), route);
      }
      expect(find.text(Strings.navTools), findsOneWidget);
      expect(find.text(Strings.navSettings), findsNothing);
      for (final route in [
        Routes.routines,
        Routes.cardio,
        Routes.exercises,
        Routes.home,
        Routes.home,
      ]) {
        await soft(tester, 260);
        expect(location(c), route);
      }
      expect(find.text(Strings.navHome), findsOneWidget);
      expect(find.byType(AppDrawer), findsNothing, reason: 'soft != hard');
    });

    testWidgets('hard right opens the menu; no page swipes while it is open', (
      tester,
    ) async {
      final c = await pumpApp(tester);
      await soft(tester, -260);
      expect(location(c), Routes.exercises);

      await hardRight(tester);
      expect(find.byType(AppDrawer), findsOneWidget);
      expect(location(c), Routes.exercises, reason: 'not the previous page');
      expect(
        tester.widget<PageView>(find.byType(PageView)).physics,
        isA<NeverScrollableScrollPhysics>(),
      );
      // A soft left on the open drawer closes it; the page stays.
      await soft(tester, -260, y: 300);
      expect(find.byType(AppDrawer), findsNothing);
      expect(location(c), Routes.exercises);
      expect(tester.widget<PageView>(find.byType(PageView)).physics, isNull);
    });

    for (final page in [
      Routes.home,
      Routes.exercises,
      Routes.cardio,
      Routes.routines,
      Routes.tools,
    ]) {
      testWidgets('$page: hard right opens the menu and stays on the page', (
        tester,
      ) async {
        final c = await pumpApp(tester, location: page);
        await hardRight(tester);
        expect(find.byType(AppDrawer), findsOneWidget);
        expect(location(c), page);
      });
    }

    testWidgets('system back on a main page returns to Home', (tester) async {
      final c = await pumpApp(tester);
      c.read(routerProvider).go(Routes.tools);
      await settle(tester);
      expect(find.text(Strings.navTools), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(location(c), Routes.home);
      expect(find.text(Strings.navHome), findsOneWidget);
    });

    testWidgets('system back with the menu open only closes the menu', (
      tester,
    ) async {
      final c = await pumpApp(tester);
      c.read(routerProvider).go(Routes.routines);
      await settle(tester);
      await hardRight(tester);
      expect(find.byType(AppDrawer), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(AppDrawer), findsNothing);
      expect(location(c), Routes.routines);
    });

    testWidgets('a detail page opens over the pager and returns to it', (
      tester,
    ) async {
      final env = await openAt(tester, (_) => Routes.tools);
      await tester.tap(find.text(Strings.titleCalendar));
      await settle(tester);
      expect(location(env.c), Routes.toolsCalendar);
      await tester.tap(find.bySemanticsLabel(Strings.backToTools));
      await settle(tester);
      expect(location(env.c), Routes.tools);
      // The pager is still on Tools: a soft right goes to Routines.
      await soft(tester, 260);
      expect(location(env.c), Routes.routines);
    });
  });

  group('modal open: no page swipes (NAV-15)', () {
    testWidgets('the category filter sheet on Exercises', (tester) async {
      final env = await openAt(
        tester,
        (_) => Routes.exercises,
        seed: (r) async {
          final chest = await r.categories.create('Chest');
          await r.exercises.create(name: 'Bench Press', categoryId: chest.id);
          return {};
        },
      );
      await openCategoryFilter(tester);
      expect(find.byType(AppBottomSheet), findsOneWidget);
      final inSheetY = tester.getCenter(inSheet('Chest')).dy;
      for (final (dx, y) in [
        (-260.0, 40.0), // on the barrier
        (260.0, 40.0),
        (-260.0, inSheetY), // on the sheet
        (260.0, inSheetY),
      ]) {
        await soft(tester, dx, y: y);
        expect(location(env.c), Routes.exercises, reason: '$dx at $y');
        expect(find.byType(AppBottomSheet), findsOneWidget);
      }
    });

    testWidgets('the New cardio activity sheet on Cardio', (tester) async {
      final env = await openAt(tester, (_) => Routes.cardio, seed: seedBench);
      await tester.tap(find.byType(FloatingActionButton));
      await settle(tester);
      expect(find.text(Strings.newCardioActivity), findsOneWidget);
      final inSheetY = tester
          .getCenter(
            find.descendant(
              of: find.byType(AppBottomSheet),
              matching: find.text(Strings.fieldsToLog),
            ),
          )
          .dy;
      for (final (dx, y) in [
        (-260.0, 40.0), // on the barrier: Routines, if it leaked through
        (260.0, 40.0), // Exercises
        (-260.0, inSheetY),
        (260.0, inSheetY),
      ]) {
        await soft(tester, dx, y: y);
        expect(location(env.c), Routes.cardio, reason: '$dx at $y');
        expect(find.text(Strings.newCardioActivity), findsOneWidget);
      }
    });

    testWidgets('a dialog on Settings', (tester) async {
      final env = await openAt(tester, (_) => Routes.settings);
      await reveal(tester, find.text(Strings.importExport));
      await tester.tap(find.text(Strings.importExport));
      await settle(tester);
      expect(find.byType(ImportExportDialog), findsOneWidget);
      final inDialogY = tester.getCenter(find.byType(ImportExportDialog)).dy;
      for (final y in [40.0, inDialogY]) {
        await soft(tester, 260, y: y); // right: Tools, if it leaked through
        expect(location(env.c), Routes.settings, reason: 'at $y');
        expect(find.byType(ImportExportDialog), findsOneWidget);
      }
    });
  });

  group('detail pages (NAV-12)', () {
    testWidgets('hard right is the back arrow', (tester) async {
      final env = await openAt(tester, (_) => Routes.tools);
      unawaited(env.c.read(routerProvider).push(Routes.toolsCalendar));
      await settle(tester);
      await hardRight(tester);
      expect(location(env.c), Routes.tools);
      expect(find.text(Strings.navTools), findsOneWidget);
      expect(find.byType(AppDrawer), findsNothing, reason: 'no menu');
    });

    for (final (name, route) in [
      ('Weight (tabbed)', Routes.toolsWeight),
      ('History (period)', Routes.toolsHistory),
      ('Statistics (period)', Routes.toolsStatistics),
    ]) {
      testWidgets('$name: hard right goes back to Tools, not the menu', (
        tester,
      ) async {
        final env = await openAt(tester, (_) => Routes.tools, seed: seedBench);
        unawaited(env.c.read(routerProvider).push(route));
        await settle(tester);
        expect(location(env.c), route);
        await hardRight(tester);
        expect(location(env.c), Routes.tools);
        expect(find.text(Strings.navTools), findsOneWidget);
        expect(find.byType(AppDrawer), findsNothing, reason: 'no menu');
      });
    }

    testWidgets('Edit exercise: hard right is its X, back to where it was '
        'opened from', (tester) async {
      final env = await openAt(
        tester,
        (_) => Routes.exercises,
        seed: seedBench,
      );
      final id = env.ids['exercise']!;
      final router = env.c.read(routerProvider);
      // Over the exercise page.
      unawaited(router.push(Routes.exercise(id)));
      await settle(tester);
      unawaited(router.push(Routes.editExercise(id)));
      await settle(tester);
      expect(find.text(Strings.titleEditExercise), findsOneWidget);
      await hardRight(tester);
      expect(location(env.c), Routes.exercise(id));
      expect(find.text(Strings.titleEditExercise), findsNothing);
      // Over Exercises: the X, then the hard right, do the same.
      router.pop();
      await settle(tester);
      expect(location(env.c), Routes.exercises);
      unawaited(router.push(Routes.editExercise(id)));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await settle(tester);
      expect(location(env.c), Routes.exercises, reason: 'the X');
      unawaited(router.push(Routes.editExercise(id)));
      await settle(tester);
      await hardRight(tester);
      expect(location(env.c), Routes.exercises, reason: 'the hard right');
      expect(find.byType(AppDrawer), findsNothing);
    });

    testWidgets('Edit exercise with unsaved changes asks first (DISC-2)', (
      tester,
    ) async {
      final env = await openAt(
        tester,
        (_) => Routes.exercises,
        seed: seedBench,
      );
      final id = env.ids['exercise']!;
      unawaited(env.c.read(routerProvider).push(Routes.editExercise(id)));
      await settle(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'Bench Press'),
        'Bench Press 2',
      );
      await tester.pump();
      await hardRight(tester);
      expect(find.text(Strings.discardChangesTitle), findsOneWidget);
      await tester.tap(find.text(Strings.discard));
      await settle(tester);
      expect(location(env.c), Routes.exercises);
      final exercise = await db(tester, () => env.r.exercises.byId(id));
      expect(exercise!.name, 'Bench Press', reason: 'not saved');
    });

    testWidgets('an exercise opened from a run goes back to the run', (
      tester,
    ) async {
      final env = await openAt(
        tester,
        (_) => Routes.routineRun,
        seed: (r) async {
          final bench = await r.exercises.create(name: 'Bench Press');
          final routine = await r.routines.create(
            name: 'Push',
            exerciseIds: [bench.id],
          );
          await r.runs.start(routine.id, at: at(2026, 10, 12, 14, 0, 120));
          return {'exercise': bench.id};
        },
      );
      expect(location(env.c), Routes.routineRun);
      final id = env.ids['exercise']!;
      unawaited(env.c.read(routerProvider).push(Routes.exerciseInRun(id)));
      await settle(tester);
      expect(location(env.c), Routes.exercise(id));
      await hardRight(tester);
      expect(location(env.c), Routes.routineRun);
      expect(find.text('Push'), findsWidgets);
      expect(find.byType(AppDrawer), findsNothing);
    });

    testWidgets('a cardio activity opened from a run goes back to the run', (
      tester,
    ) async {
      late String stairs;
      final env = await openAt(
        tester,
        (_) => Routes.routineRun,
        seed: (r) async {
          final ids = await seedCardio(r);
          stairs = ids['cardio']!;
          await r.runs.start(ids['routine']!, at: at(2026, 10, 12, 14, 0, 120));
          return ids;
        },
      );
      expect(location(env.c), Routes.routineRun);
      unawaited(env.c.read(routerProvider).push(Routes.exerciseInRun(stairs)));
      await settle(tester);
      expect(location(env.c), Routes.exercise(stairs));
      expect(find.text(Strings.finishSession), findsOneWidget);
      await hardRight(tester);
      expect(location(env.c), Routes.routineRun);
      expect(find.text('Mixed'), findsWidgets);
      expect(find.byType(AppDrawer), findsNothing);
    });

    testWidgets('Edit cardio activity: hard right is its X; unsaved changes '
        'ask first (DISC-2)', (tester) async {
      final env = await openAt(tester, (_) => Routes.cardio, seed: seedCardio);
      final id = env.ids['cardio']!;
      final router = env.c.read(routerProvider);
      unawaited(router.push(Routes.cardioActivity(id)));
      await settle(tester);
      unawaited(router.push(Routes.editCardio(id)));
      await settle(tester);
      expect(find.text(Strings.titleEditCardio), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Stairmaster'),
        'Stairs',
      );
      await tester.tap(find.text('Heart rate'));
      await tester.pump();
      await hardRight(tester);
      expect(find.text(Strings.discardChangesTitle), findsOneWidget);
      await tester.tap(find.text(Strings.discard));
      await settle(tester);
      expect(find.text(Strings.titleEditCardio), findsNothing);
      expect(location(env.c), Routes.cardioActivity(id));
      expect(find.byType(AppDrawer), findsNothing);
      final exercise = await db(tester, () => env.r.exercises.byId(id));
      expect(exercise!.name, 'Stairmaster', reason: 'not saved');
      final fields = await db(tester, () => env.r.cardioFields.fields(id));
      expect([for (final f in fields) f.preset], [CardioPreset.level]);
      // The X does the same.
      unawaited(router.push(Routes.editCardio(id)));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await settle(tester);
      expect(location(env.c), Routes.cardioActivity(id));
    });

    testWidgets('Edit session (cardio): hard right asks first after a '
        'change, leaves at once when unchanged (NAV-12)', (tester) async {
      final env = await openAt(tester, (_) => Routes.cardio, seed: seedCardio);
      final id = env.ids['cardio']!;
      final router = env.c.read(routerProvider);
      unawaited(router.push(Routes.cardioActivity(id)));
      await settle(tester);
      unawaited(router.push(Routes.editEntry(env.ids['cardioEntry']!)));
      await settle(tester);
      expect(find.text(Strings.titleEditSession), findsOneWidget);
      await hardRight(tester);
      expect(find.text(Strings.discardChangesTitle), findsNothing);
      expect(find.text(Strings.titleEditSession), findsNothing);
      expect(location(env.c), Routes.cardioActivity(id));

      unawaited(router.push(Routes.editEntry(env.ids['cardioEntry']!)));
      await settle(tester);
      // Since Y6 the session has interval rows (INT-9): a new row is a change.
      await tester.tap(find.text(Strings.addIntervalRow));
      await settle(tester);
      final second = find.bySemanticsLabel(Strings.intervalDurationField(2));
      expect(second, findsOneWidget);
      await hardRight(tester);
      expect(find.text(Strings.discardChangesTitle), findsOneWidget);
      await tester.tap(find.text(Strings.keepEditing));
      await tester.pumpAndSettle();
      expect(find.text(Strings.titleEditSession), findsOneWidget);
      expect(second, findsOneWidget);
      final entry = await db(
        tester,
        () => env.r.entries.watchFinishedForExercise(id).first,
      );
      expect(entry.single.entry.durationSeconds, 1500, reason: 'not saved');
    });

    testWidgets('back to where the page was opened from (Home)', (
      tester,
    ) async {
      final env = await openAt(tester, (_) => Routes.home, seed: seedBench);
      final id = env.ids['exercise']!;
      unawaited(env.c.read(routerProvider).push(Routes.exercise(id)));
      await settle(tester);
      expect(find.text('Bench Press'), findsOneWidget);
      await hardRight(tester);
      expect(location(env.c), Routes.home);
    });

    testWidgets('a soft right on a detail page without tabs does nothing', (
      tester,
    ) async {
      final env = await openAt(tester, (_) => Routes.settings);
      unawaited(env.c.read(routerProvider).push(Routes.settingsHidden));
      await settle(tester);
      await soft(tester, 260);
      expect(location(env.c), Routes.settingsHidden);
    });

    testWidgets('edit screens ask first, exactly like Close', (tester) async {
      await openHistory(tester);
      // Unchanged: leaves at once.
      await openEdit(tester);
      await hardRight(tester);
      expect(find.text(Strings.titleEditSession), findsNothing);

      await openEdit(tester);
      await tester.enterText(field(Strings.repsForSet(1)), '9');
      await tester.pump();
      await hardRight(tester);
      expect(find.text(Strings.discardChangesTitle), findsOneWidget);
      await tester.tap(find.text(Strings.keepEditing));
      await tester.pumpAndSettle();
      expect(find.text(Strings.titleEditSession), findsOneWidget);
    });

    testWidgets('gesture navigation: the system owns the edge (NAV-16)', (
      tester,
    ) async {
      final env = await openAt(tester, (_) => Routes.tools);
      tester.view.systemGestureInsets = const FakeViewPadding(left: 90);
      addTearDown(tester.view.resetSystemGestureInsets);
      unawaited(env.c.read(routerProvider).push(Routes.toolsCalendar));
      await settle(tester);

      await hardRight(tester);
      expect(
        location(env.c),
        Routes.toolsCalendar,
        reason: 'the in-app edge swipe is off; Back comes from the system',
      );
      await tester.binding.handlePopRoute(); // the system's Back
      await settle(tester);
      expect(location(env.c), Routes.tools, reason: 'popped once');
    });

    testWidgets('gesture navigation on a main page: the system owns the edge, '
        'the app opens no menu (NAV-16)', (tester) async {
      final env = await openAt(tester, (_) => Routes.home);
      tester.view.systemGestureInsets = const FakeViewPadding(left: 90);
      addTearDown(tester.view.resetSystemGestureInsets);
      await tester.pump();

      await hardRight(tester);
      // Like EdgeBackStrip on detail pages: no app edge zone, so the
      // system's Back and the menu never both react.
      expect(find.byType(AppDrawer), findsNothing);
      expect(location(env.c), Routes.home);
      // The visible alternative still opens it (NAV-18).
      await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
      await tester.pumpAndSettle();
      expect(find.byType(AppDrawer), findsOneWidget);
    });
  });

  group('tabbed pages (NAV-13)', () {
    testWidgets('hard right wins at the edge only; elsewhere tabs swipe', (
      tester,
    ) async {
      final env = await openAt(
        tester,
        (_) => Routes.exercises,
        seed: seedBench,
      );
      final id = env.ids['exercise']!;
      unawaited(env.c.read(routerProvider).push(Routes.exercise(id)));
      await settle(tester);
      await soft(tester, -260);
      expect(find.text(Strings.addSet), findsNothing, reason: 'History tab');
      expect(location(env.c), Routes.exercise(id));
      await hardRight(tester);
      expect(location(env.c), Routes.exercises, reason: 'back, not Log');
    });

    testWidgets('cardio activity: soft swipes walk Log, History, Graph '
        'without wrapping; hard right goes back to Cardio', (tester) async {
      final env = await openAt(tester, (_) => Routes.cardio, seed: seedCardio);
      final id = env.ids['cardio']!;
      unawaited(env.c.read(routerProvider).push(Routes.cardioActivity(id)));
      await settle(tester);
      final session = env.c
          .read(dateFormatterProvider)
          .entryDate(LocalDate(2026, 10, 11));
      void onTab(String tab) {
        expect(
          find.text(Strings.finishSession),
          tab == Strings.tabLog ? findsOneWidget : findsNothing,
          reason: tab,
        );
        expect(
          find.text(session),
          tab == Strings.tabHistory ? findsOneWidget : findsNothing,
          reason: tab,
        );
        expect(
          find.text(Strings.statSessions),
          tab == Strings.tabGraph ? findsOneWidget : findsNothing,
          reason: tab,
        );
      }

      // Below the Graph's chart (the chart's own drags win, NAV-15).
      const y = 760.0;
      onTab(Strings.tabLog);
      await soft(tester, 260, y: y); // the first tab: nothing earlier
      onTab(Strings.tabLog);
      expect(location(env.c), Routes.cardioActivity(id));
      await soft(tester, -260, y: y);
      onTab(Strings.tabHistory);
      await soft(tester, -260, y: y);
      onTab(Strings.tabGraph);
      await soft(tester, -260, y: y); // the last tab: no wrap
      onTab(Strings.tabGraph);
      await soft(tester, 260, y: y);
      onTab(Strings.tabHistory);
      await soft(tester, 260, y: y);
      onTab(Strings.tabLog);
      expect(location(env.c), Routes.cardioActivity(id));

      await soft(tester, -260, y: y);
      onTab(Strings.tabHistory);
      await hardRight(tester);
      expect(location(env.c), Routes.cardio, reason: 'back, not Log');
      expect(find.byType(AppDrawer), findsNothing, reason: 'no menu');
    });

    testWidgets('Weight: tabs swipe and keep their state', (tester) async {
      await openAt(
        tester,
        (_) => Routes.toolsWeight,
        seed: (r) async {
          await seedBody(r);
          return {};
        },
      );
      expect(find.text('Last 11'), findsOneWidget); // body fat, at "–"
      await tester.tap(
        find.bySemanticsLabel(Strings.increaseField('Body fat')),
      );
      await tester.pump();
      expect(find.text('12'), findsOneWidget);

      await soft(tester, -260);
      expect(find.text('Wed, 25 Mar 2026'), findsOneWidget); // History
      expect(find.text(Strings.saveEntry), findsNothing);
      await soft(tester, -260);
      expect(find.text('Last 3 months'), findsOneWidget); // Graph
      await tester.tap(find.text('All'));
      await settle(tester);
      expect(find.text('Since 24 Feb'), findsOneWidget);
      await soft(tester, -260);
      expect(find.text('Since 24 Feb'), findsOneWidget, reason: 'last tab');
      await soft(tester, 260);
      await soft(tester, 260);
      expect(find.text(Strings.saveEntry), findsOneWidget); // Log
      expect(find.text('12'), findsOneWidget, reason: 'kept (NAV-13)');
      await soft(tester, -260);
      await soft(tester, -260);
      expect(
        find.text('Since 24 Feb'),
        findsOneWidget,
        reason: 'the range is kept too (BODY-16)',
      );
    });

    testWidgets('Weight: after a save the form starts over', (tester) async {
      final env = await openAt(
        tester,
        (_) => Routes.toolsWeight,
        seed: (r) async {
          await seedBody(r);
          return {};
        },
      );
      await tester.tap(find.text(Strings.addMeasurementChip('Waist')));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(Strings.increaseField('Waist')));
      await tester.pump();
      await tester.tap(find.text(Strings.saveEntry));
      await settle(tester);
      expect(await db(tester, () => env.r.body.watchAll().first), hasLength(4));
      await tester.tap(find.text(Strings.tabLog));
      await settle(tester);
      // A fresh form: the saved Waist is a card again, at "–" (BODY-11/12).
      expect(find.text('Last 1'), findsOneWidget);
      expect(find.text(Strings.noValue), findsNWidgets(2));
    });
  });

  group('period pages (NAV-14, NAV-15)', () {
    Future<Map<String, String>> seedWeeks(TestRepos r) async {
      for (final (name, d) in [
        ('This Week', at(2026, 10, 10, 10, 0, 120)),
        ('Week Before', at(2026, 10, 1, 10, 0, 120)),
        ('Two Weeks Before', at(2026, 9, 24, 10, 0, 120)),
        ('First Of Sept', at(2026, 9, 1, 10, 0, 120)),
        ('August', at(2026, 8, 20, 10, 0, 120)),
      ]) {
        final ex = await r.exercises.create(name: name);
        await finished(r, ex, d, [const SetData(reps: 5, weightKg: 20)]);
      }
      return {};
    }

    testWidgets('History (all): a week per swipe, never past today', (
      tester,
    ) async {
      await openAt(tester, (_) => Routes.toolsHistory, seed: seedWeeks);
      void only(String name) {
        for (final n in ['This Week', 'Week Before', 'Two Weeks Before']) {
          expect(find.text(n), n == name ? findsOneWidget : findsNothing);
        }
      }

      only('This Week');
      await soft(tester, 260, y: 900); // right = earlier
      only('Week Before');
      await soft(tester, 260, y: 900);
      only('Two Weeks Before');
      await soft(tester, -260, y: 900); // left = later
      only('Week Before');
      await soft(tester, -260, y: 900);
      only('This Week');
      await soft(tester, -260, y: 900); // already ends today
      only('This Week');
    });

    testWidgets('Calendar: a month per swipe; the pills scroll themselves', (
      tester,
    ) async {
      final env = await openAt(
        tester,
        (_) => Routes.toolsCalendar,
        seed: seedWeeks,
      );
      final dates = env.c.read(dateFormatterProvider);
      bool selected(int year, int month) => tester
          .widget<PillChip>(
            find.ancestor(
              of: find.text(dates.monthYear(year, month)),
              matching: find.byType(PillChip),
            ),
          )
          .selected;
      final pills = find
          .ancestor(
            of: find.text(dates.monthYear(2026, 10)),
            matching: find.byType(Scrollable),
          )
          .first;

      expect(selected(2026, 10), isTrue);
      // A drag on the pills scrolls them, not the month.
      await tester.drag(pills, const Offset(-200, 0));
      await settle(tester);
      expect(selected(2026, 10), isTrue);

      await soft(tester, 260); // right = earlier: September, the 1st
      expect(selected(2026, 9), isTrue);
      expect(find.text('First Of Sept'), findsOneWidget);
      await soft(tester, 260);
      expect(selected(2026, 8), isTrue);
      await soft(tester, 260); // the first pill: nothing further
      expect(selected(2026, 8), isTrue);
      await soft(tester, -260);
      await soft(tester, -260); // back in October: today is selected
      expect(selected(2026, 10), isTrue);
      expect(find.text('First Of Sept'), findsNothing);
    });

    testWidgets('Calendar: a month pill selects as a swipe does: the 1st, '
        'or today in the current month (NAV-18)', (tester) async {
      final env = await openAt(
        tester,
        (_) => Routes.toolsCalendar,
        seed: seedWeeks,
      );
      final dates = env.c.read(dateFormatterProvider);
      Finder pill(int year, int month) => find.ancestor(
        of: find.text(dates.monthYear(year, month)),
        matching: find.byType(PillChip),
      );
      String day(int month, int d) =>
          dates.entryDate(LocalDate(2026, month, d));

      expect(find.text(day(10, 12)), findsOneWidget, reason: 'today');
      await tester.tap(pill(2026, 9));
      await settle(tester);
      expect(tester.widget<PillChip>(pill(2026, 9)).selected, isTrue);
      expect(find.text(day(9, 1)), findsOneWidget);
      expect(find.text('First Of Sept'), findsOneWidget);
      expect(find.text(day(10, 12)), findsNothing);

      await tester.tap(pill(2026, 10));
      await settle(tester);
      expect(tester.widget<PillChip>(pill(2026, 10)).selected, isTrue);
      expect(find.text(day(10, 12)), findsOneWidget, reason: 'today again');
      expect(find.text('First Of Sept'), findsNothing);
    });

    testWidgets('a drag from 40 dp off the edge is soft, not a back '
        '(NAV-10)', (tester) async {
      final env = await openAt(tester, (_) => Routes.tools, seed: seedWeeks);
      unawaited(env.c.read(routerProvider).push(Routes.toolsCalendar));
      await settle(tester);
      final dates = env.c.read(dateFormatterProvider);
      bool selected(int year, int month) => tester
          .widget<PillChip>(
            find.ancestor(
              of: find.text(dates.monthYear(year, month)),
              matching: find.byType(PillChip),
            ),
          )
          .selected;
      expect(selected(2026, 10), isTrue);
      await tester.dragFrom(const Offset(40, 400), const Offset(240, 0));
      await settle(tester);
      expect(location(env.c), Routes.toolsCalendar, reason: 'not back');
      expect(selected(2026, 9), isTrue, reason: 'right = earlier month');
    });
  });
}
