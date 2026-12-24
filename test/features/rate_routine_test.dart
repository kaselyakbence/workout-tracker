import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/finish_celebration.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/finish_motion.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/records.dart';
import 'package:workoutlog/features/records/new_record_sheet.dart';
import 'package:workoutlog/features/records/record_details_sheet.dart';
import 'package:workoutlog/features/records/record_providers.dart';
import 'package:workoutlog/features/records/record_widgets.dart';
import 'package:workoutlog/features/routines/rate_routine_screen.dart';
import 'package:workoutlog/shared/widgets/finished_entry_card.dart';
import 'package:workoutlog/shared/widgets/rating_stars.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// The rating page (sprint 9, Z1; RATE-1 to RATE-6, boards 170 and 171).
void main() {
  const set = SetData(reps: 8, weightKg: 60);

  /// Mon 12 Oct 2026, 17:00 UTC, so the run below took 42 minutes
  /// whatever zone the machine is in.
  FakeClock clockAt17() => FakeClock(DateTime.utc(2026, 10, 12, 17));

  Future<void> log(
    TestRepos r,
    String exerciseId,
    int h,
    int m, {
    bool finish = true,
  }) async {
    final d = await r.entries.addDraftSet(
      exerciseId: exerciseId,
      set: set,
      performedAt: at(2026, 10, 12, h, m),
    );
    if (finish) await r.entries.finishDraft(d.entry.id);
  }

  /// "Push day" (Bench, Fly) started at 16:18, with [done] finished; the
  /// run screen is open.
  Future<({ProviderContainer c, TestRepos r, Map<String, String> ids})> open(
    WidgetTester tester, {
    List<String> done = const ['Bench', 'Fly'],
    List<String> drafts = const [],
    bool started = true,
    String? location,
  }) async {
    final r = TestRepos.over(openTestDb(), clockAt17());
    final ids = (await tester.runAsync(() async {
      await r.seeAllHints();
      final ids = {
        for (final n in ['Bench', 'Fly', 'Squat'])
          n: (await r.exercises.create(name: n)).id,
      };
      ids['push'] = (await r.routines.create(
        name: 'Push day',
        exerciseIds: [ids['Bench']!, ids['Fly']!],
      )).id;
      ids['legs'] = (await r.routines.create(
        name: 'Leg day',
        exerciseIds: [ids['Squat']!],
      )).id;
      if (started) {
        await r.runs.start(ids['push']!, at: at(2026, 10, 12, 16, 18));
      }
      for (final (i, n) in done.indexed) {
        await log(r, ids[n]!, 16, 25 + i * 10);
      }
      for (final n in drafts) {
        await log(r, ids[n]!, 16, 50, finish: false);
      }
      return ids;
    }))!;
    final c = await pumpApp(
      tester,
      db: r.db,
      clock: r.clock,
      location: location ?? Routes.routineRun,
    );
    await settle(tester);
    return (c: c, r: r, ids: ids);
  }

  String path(ProviderContainer c) => c.read(routerProvider).state.uri.path;
  final page = find.byType(RateRoutineScreen);

  Future<List<RoutineCompletionRowView>> completions(
    WidgetTester tester,
    TestRepos r,
  ) => db(
    tester,
    () async => [
      for (final c in await r.db.select(r.db.routineCompletions).get())
        (name: c.routineName, rating: c.rating, note: c.note),
    ],
  );

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await settle(tester);
  }

  Future<void> tapStar(WidgetTester tester, int n) async {
    await tester.tap(find.byKey(ValueKey('star$n')));
    await tester.pumpAndSettle();
  }

  int filled(WidgetTester tester) => tester
      .widgetList<RatingStar>(find.byType(RatingStar))
      .where((s) => s.filled)
      .length;

  final finishWorkout = find.text(Strings.finishWorkout);
  final save = find.text(Strings.save);
  final skip = find.text(Strings.skip);

  group('where it opens (RATE-1)', () {
    testWidgets('Finish workout as planned: the page, not Home', (
      tester,
    ) async {
      final env = await open(tester);
      await tester.tap(finishWorkout);
      await settle(tester);
      expect(page, findsOneWidget);
      expect(find.text(Strings.routineFinished), findsOneWidget);
      expect(find.text('Push day'), findsOneWidget);
      expect(find.text('Mon, 12 Oct 2026 · 42 min'), findsOneWidget);
      expect(find.text(Strings.howWasIt), findsOneWidget);
      expect(find.text(Strings.notesPlaceholder), findsOneWidget);
      // The run's sessions, newest first (RATE-2).
      expect(
        [
          for (final card in tester.widgetList<FinishedEntryCard>(
            find.byType(FinishedEntryCard),
          ))
            card.entry.exercise.name,
        ],
        ['Fly', 'Bench'],
      );
      expect(await completions(tester, env.r), [
        (name: 'Push day', rating: null, note: null),
      ]);
    });

    for (final button in [Strings.finishKeep, Strings.finishAndUpdate]) {
      testWidgets('after the Finish dialog, "$button"', (tester) async {
        await open(tester, done: ['Bench']);
        await tester.tap(finishWorkout);
        await settle(tester);
        expect(page, findsNothing);
        await tapText(tester, button);
        expect(page, findsOneWidget);
      });
    }

    testWidgets('Keep training stays on the run, which still works', (
      tester,
    ) async {
      final env = await open(tester, done: ['Bench']);
      await tester.tap(finishWorkout);
      await settle(tester);
      await tapText(tester, Strings.keepTraining);
      expect(path(env.c), Routes.routineRun);
      expect(page, findsNothing);
      await tester.tap(finishWorkout);
      await settle(tester);
      expect(find.text(Strings.keepTraining), findsOneWidget);
    });

    testWidgets('a second tap on Finish workout does nothing', (tester) async {
      final env = await open(tester);
      await tester.tap(finishWorkout);
      await tester.tap(finishWorkout);
      await settle(tester);
      expect(page, findsOneWidget);
      expect(await completions(tester, env.r), hasLength(1));
    });

    testWidgets('it waits for the finish animation; the run is finished at '
        'once (A153)', (tester) async {
      final env = await open(tester);
      env.c
          .read(finishCelebrationProvider.notifier)
          .play(FinishKind.routine, routineName: 'Push day');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(finishWorkout);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(await completions(tester, env.r), hasLength(1));
      expect(page, findsNothing);
      // The run stays on screen, and a tap on it does nothing.
      expect(find.text('Bench'), findsOneWidget);
      await tester.tap(finishWorkout);
      await settle(tester);
      expect(page, findsOneWidget);
      expect(await completions(tester, env.r), hasLength(1));
    });

    /// Finish workout tapped during the animation, with a new record: its
    /// sheet is open over the run.
    Future<ProviderContainer> openWithRecord(WidgetTester tester) async {
      final env = await open(tester);
      final bench = await db(
        tester,
        () => env.r.entries.finishedForExercise(env.ids['Bench']!),
      );
      env.c
          .read(finishCelebrationProvider.notifier)
          .play(FinishKind.routine, routineName: 'Push day');
      env.c.read(newRecordsProvider.notifier).offer(bench.single, [
        _heaviest(bench.single),
      ], null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(finishWorkout);
      await settle(tester);
      expect(find.byType(NewRecordSheet), findsOneWidget);
      expect(page, findsNothing);
      return env.c;
    }

    testWidgets('it waits for the new-record sheet to close (A153)', (
      tester,
    ) async {
      await openWithRecord(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(NewRecordSheet), findsNothing);
      expect(page, findsOneWidget);
    });

    testWidgets("a row of that sheet opens the record's details (PR-5); the "
        'page waits for them too', (tester) async {
      await openWithRecord(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(NewRecordSheet),
          matching: find.text(recordKindLabel(RecordKind.heaviest)),
        ),
      );
      await settle(tester);
      expect(find.byType(NewRecordSheet), findsNothing);
      expect(find.byType(RecordDetailsSheet), findsOneWidget);
      expect(page, findsNothing);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(RecordDetailsSheet), findsNothing);
      expect(page, findsOneWidget);
    });

    testWidgets('and for the session a details row opens (PR-9)', (
      tester,
    ) async {
      final c = await openWithRecord(tester);
      // The one session has no record by the app's rule, so the details
      // are empty here: push what their row pushes, right after a close.
      final navigator = Navigator.of(
        tester.element(find.byType(NewRecordSheet)),
      )..pop();
      expect(navigator.mounted, isTrue);
      unawaited(c.read(routerProvider).push<void>(Routes.toolsRecords));
      await settle(tester);
      expect(path(c), Routes.toolsRecords);
      expect(page, findsNothing);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(page, findsOneWidget);
    });

    testWidgets('leaving the run screen meanwhile: it does not open (A164)', (
      tester,
    ) async {
      final env = await open(tester);
      env.c
          .read(finishCelebrationProvider.notifier)
          .play(FinishKind.routine, routineName: 'Push day');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(finishWorkout);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(path(env.c), isNot(Routes.routineRun));
      expect(page, findsNothing);
      expect(await completions(tester, env.r), hasLength(1));
    });
  });

  group('where it does not open (RATE-1)', () {
    testWidgets('Finish it and start (ROUT-4)', (tester) async {
      final env = await open(tester, location: Routes.routines);
      unawaited(
        env.c.read(routerProvider).push<void>(Routes.routine(env.ids['legs']!)),
      );
      await settle(tester);
      await tester.tap(find.byTooltip(Strings.startRoutine));
      await settle(tester);
      await tapText(tester, Strings.finishAndStart);
      expect(path(env.c), Routes.routineRun);
      expect(page, findsNothing);
      expect(await completions(tester, env.r), hasLength(1));
    });

    testWidgets('Discard workout (ROUT-17)', (tester) async {
      final env = await open(tester, done: []);
      await tapText(tester, Strings.discardWorkout);
      await tester.tap(find.text(Strings.discard));
      await settle(tester);
      expect(path(env.c), Routes.routines);
      expect(page, findsNothing);
      expect(await completions(tester, env.r), isEmpty);
    });

    testWidgets('nothing done, a draft in progress: Home', (tester) async {
      final env = await open(tester, done: [], drafts: ['Bench']);
      await tester.tap(finishWorkout);
      await settle(tester);
      await tapText(tester, Strings.finishKeep);
      expect(path(env.c), Routes.home);
      expect(page, findsNothing);
      expect(await completions(tester, env.r), isEmpty);
    });

    testWidgets('the routine was deleted during its run: Home', (tester) async {
      final env = await open(tester);
      await db(tester, () => env.r.routines.delete(env.ids['push']!));
      await settle(tester);
      await tester.tap(finishWorkout);
      await settle(tester);
      expect(path(env.c), Routes.home);
      expect(page, findsNothing);
      expect(await completions(tester, env.r), isEmpty);
    });

    testWidgets('an expired run (ROUT-10)', (tester) async {
      final r = TestRepos.over(openTestDb(), clockAt17());
      await tester.runAsync(() async {
        final bench = await r.exercises.create(name: 'Bench');
        final push = await r.routines.create(
          name: 'Push day',
          exerciseIds: [bench.id],
        );
        await r.runs.start(push.id, at: at(2026, 10, 11, 9));
        final d = await r.entries.addDraftSet(
          exerciseId: bench.id,
          set: set,
          performedAt: at(2026, 10, 11, 9, 5),
        );
        await r.entries.finishDraft(d.entry.id);
        // `finished_at` comes from the clock: date it like the session.
        await r.db.customStatement(
          'UPDATE entries SET created_at = performed_at, '
          'finished_at = performed_at',
        );
      });
      final c = await pumpApp(tester, db: r.db, clock: r.clock, location: '/');
      await settle(tester);
      expect(await completions(tester, r), hasLength(1));
      expect(path(c), Routes.home);
      expect(page, findsNothing);
    });

    testWidgets('an exercise finished without a routine', (tester) async {
      final env = await open(
        tester,
        done: [],
        drafts: ['Bench'],
        started: false,
        location: Routes.home,
      );
      unawaited(
        env.c
            .read(routerProvider)
            .push<void>(Routes.exercise(env.ids['Bench']!)),
      );
      await settle(tester);
      await tapText(tester, Strings.finishExercise);
      expect(page, findsNothing);
    });
  });

  group('stars and buttons (RATE-3, RATE-4)', () {
    Future<({ProviderContainer c, TestRepos r, Map<String, String> ids})> rate(
      WidgetTester tester,
    ) async {
      final env = await open(tester);
      await tester.tap(finishWorkout);
      await settle(tester);
      expect(page, findsOneWidget);
      return env;
    }

    testWidgets('empty: five outlined stars and Skip alone; Skip goes Home '
        'and stores nothing', (tester) async {
      final env = await rate(tester);
      expect(find.byType(RatingStar), findsNWidgets(5));
      expect(filled(tester), 0);
      expect(save, findsNothing);
      await tapText(tester, Strings.skip);
      expect(path(env.c), Routes.home);
      expect(page, findsNothing);
      expect(await completions(tester, env.r), [
        (name: 'Push day', rating: null, note: null),
      ]);
    });

    testWidgets('the fourth star fills four, another changes it, the same '
        'one clears it', (tester) async {
      await rate(tester);
      await tapStar(tester, 4);
      expect(filled(tester), 4);
      expect(save, findsOneWidget);
      expect(tester.getRect(save).bottom, lessThan(tester.getRect(skip).top));
      await tapStar(tester, 2);
      expect(filled(tester), 2);
      await tapStar(tester, 2);
      expect(filled(tester), 0);
      expect(save, findsNothing);
      expect(skip, findsOneWidget);
    });

    for (final (name, stars, note, stored) in [
      ('score only', 4, '', (name: 'Push day', rating: 4, note: null)),
      (
        'note only',
        null,
        '  Felt strong. ',
        (name: 'Push day', rating: null, note: 'Felt strong.'),
      ),
      (
        'score and note',
        5,
        'Felt strong.',
        (name: 'Push day', rating: 5, note: 'Felt strong.'),
      ),
    ]) {
      testWidgets('Save: $name', (tester) async {
        final env = await rate(tester);
        if (stars != null) await tapStar(tester, stars);
        if (note.isNotEmpty) {
          await tester.enterText(find.byType(TextField), note);
          await tester.pumpAndSettle();
        }
        await tapText(tester, Strings.save);
        expect(path(env.c), Routes.home);
        expect(page, findsNothing);
        expect(await completions(tester, env.r), [stored]);
      });
    }

    testWidgets('a note of spaces is nothing: Skip alone', (tester) async {
      await rate(tester);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pumpAndSettle();
      expect(save, findsNothing);
    });

    testWidgets('Skip with a score stores nothing and does not ask', (
      tester,
    ) async {
      final env = await rate(tester);
      await tapStar(tester, 3);
      await tapText(tester, Strings.skip);
      expect(path(env.c), Routes.home);
      expect(await completions(tester, env.r), [
        (name: 'Push day', rating: null, note: null),
      ]);
    });

    final leave = <String, Future<void> Function(WidgetTester)>{
      'system Back': (t) async {
        await t.binding.handlePopRoute();
        await settle(t);
      },
      'the edge swipe': (t) async {
        await t.dragFrom(const Offset(4, 400), const Offset(240, 0));
        await settle(t);
      },
    };
    for (final MapEntry(key: name, value: go) in leave.entries) {
      testWidgets('$name is Skip; with input it asks first', (tester) async {
        final env = await rate(tester);
        await tapStar(tester, 4);
        await go(tester);
        expect(find.text(Strings.discardChangesTitle), findsOneWidget);
        expect(find.text(Strings.discardRatingBody), findsOneWidget);
        await tapText(tester, Strings.keepEditing);
        expect(page, findsOneWidget);
        expect(filled(tester), 4);
        await go(tester);
        await tapText(tester, Strings.discard);
        expect(path(env.c), Routes.home);
        expect(page, findsNothing);
        expect(await completions(tester, env.r), [
          (name: 'Push day', rating: null, note: null),
        ]);
      });

      testWidgets('$name with nothing entered goes Home without asking', (
        tester,
      ) async {
        final env = await rate(tester);
        await go(tester);
        expect(find.text(Strings.discardChangesTitle), findsNothing);
        expect(path(env.c), Routes.home);
        expect(page, findsNothing);
      });
    }
  });

  testWidgets('a leftover draft saved later joins the run, asks nothing and '
      'keeps the rating (RATE-6)', (tester) async {
    final env = await open(tester, done: ['Bench'], drafts: ['Fly']);
    await tester.tap(finishWorkout);
    await settle(tester);
    await tapText(tester, Strings.finishKeep);
    await tapStar(tester, 4);
    await tapText(tester, Strings.save);
    expect(path(env.c), Routes.home);

    unawaited(
      env.c.read(routerProvider).push<void>(Routes.exercise(env.ids['Fly']!)),
    );
    await settle(tester);
    await tapText(tester, Strings.finishExercise);
    expect(page, findsNothing);
    expect(await completions(tester, env.r), [
      (name: 'Push day', rating: 4, note: null),
    ]);
    final id = (await db(
      tester,
      () => env.r.db.select(env.r.db.routineCompletions).getSingle(),
    )).id;
    final sessions = await db(
      tester,
      () => env.r.entries.watchFinishedOfCompletion(id).first,
    );
    expect([for (final s in sessions) s.exercise.name], ['Fly', 'Bench']);
  });

  testWidgets('360 dp at 1.3x with the keyboard open: nothing overflows, '
      'the note and Save stay in reach above it', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final env = await open(tester);
    await tester.tap(finishWorkout);
    await settle(tester);
    await tester.tap(find.byType(TextField));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'one\ntwo\nthree\nfour');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(skip).bottom, lessThanOrEqualTo(740 - 300));
    // The line being typed is above the buttons.
    final editable = tester.state<EditableTextState>(find.byType(EditableText));
    final caret = editable.renderEditable.getLocalRectForCaret(
      editable.textEditingValue.selection.extent,
    );
    final line = editable.renderEditable.localToGlobal(caret.bottomLeft).dy;
    expect(line, inInclusiveRange(20, tester.getRect(save).top));
    // A star works with the keyboard open.
    await tester.ensureVisible(find.byKey(const ValueKey('star5')));
    await tester.pumpAndSettle();
    await tapStar(tester, 5);
    expect(filled(tester), 5);
    // Save, with the keyboard still open.
    await tapText(tester, Strings.save);
    expect(await completions(tester, env.r), [
      (name: 'Push day', rating: 5, note: 'one\ntwo\nthree\nfour'),
    ]);
  });

  testWidgets('a session left unfinished by a run that recorded nothing '
      'belongs to the run that finishes it (A191)', (tester) async {
    final env = await open(tester, done: [], drafts: ['Bench']);
    // Nothing is done: no record, no page.
    await tapText(tester, Strings.finishWorkout);
    await tapText(tester, Strings.finishKeep);
    expect(path(env.c), Routes.home);
    expect(await completions(tester, env.r), isEmpty);

    await db(
      tester,
      () => env.r.runs.start(env.ids['push']!, at: at(2026, 10, 12, 17)),
    );
    env.r.clock.advance(const Duration(minutes: 5));
    env.c.read(routerProvider).go(Routes.routineRun);
    await settle(tester);
    await tapText(tester, 'Bench');
    await tapText(tester, Strings.finishExercise);
    env.c.read(routerProvider).go(Routes.routineRun);
    await settle(tester);
    await tapText(tester, Strings.finishWorkout);
    await tapText(tester, Strings.finishKeep);
    expect(page, findsOneWidget);
    expect(find.byType(FinishedEntryCard), findsOneWidget);
    final latest = await db(
      tester,
      () => env.r.entries.watchLatestWorkout().first,
    );
    expect(latest.loose, isEmpty);
    expect(latest.runs.single.sessions, hasLength(1));
  });

  testWidgets(
    'a run whose only done session belongs to an earlier run is not rated',
    (tester) async {
      useTallView(tester);
      const set = SetData(reps: 8, weightKg: 60);
      final clock = FakeClock(DateTime.utc(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      await tester.runAsync(() async {
        await r.seeAllHints();
        await r.settings.setAutoStartRestTimer(false);
        final bench = (await r.exercises.create(name: 'Bench')).id;
        final fly = (await r.exercises.create(name: 'Fly')).id;
        final push = await r.routines.create(
          name: 'Push day',
          exerciseIds: [bench, fly],
        );
        await r.runs.start(push.id, at: at(2026, 10, 12, 16));
        final b = await r.entries.addDraftSet(
          exerciseId: bench,
          set: set,
          performedAt: at(2026, 10, 12, 16, 10),
        );
        await r.entries.finishDraft(b.entry.id);
        await r.entries.addDraftSet(
          exerciseId: fly,
          set: set,
          performedAt: at(2026, 10, 12, 16, 20),
        );
        await r.runs.finish(at: at(2026, 10, 12, 17));
        clock.set(DateTime.utc(2026, 10, 13, 17));
        await r.runs.start(push.id, at: at(2026, 10, 13, 16, 30));
      });
      final c = await pumpApp(
        tester,
        db: r.db,
        clock: clock,
        location: Routes.routineRun,
      );
      await settle(tester);
      Future<void> tapText(String s) async {
        await tester.tap(find.text(s));
        await settle(tester);
      }

      await tapText('Fly');
      await tapText(Strings.addSet);
      await tapText(Strings.finishExercise);
      c.read(routerProvider).go(Routes.routineRun);
      await settle(tester);
      await tapText(Strings.finishWorkout);
      await tapText(Strings.finishKeep);
      // Today: RateRoutineScreen with 0 FinishedEntryCards.
      expect(find.byType(RateRoutineScreen), findsNothing);
    },
  );
}

typedef RoutineCompletionRowView = ({String name, int? rating, String? note});

PersonalRecord _heaviest(EntryDetail d) {
  RecordValue value(double kg) => (
    value: kg,
    set: RecordSet(
      entryId: d.entry.id,
      setId: d.sets.first.id,
      position: 1,
      performedAt: d.entry.performedAt,
      reps: 8,
      weightKg: kg,
    ),
  );
  return PersonalRecord(
    kind: RecordKind.heaviest,
    best: value(60),
    was: value(55),
  );
}
