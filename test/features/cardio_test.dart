import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/exercises/category_filter.dart';
import 'package:workoutlog/features/routines/exercise_picker_sheet.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';
import 'package:workoutlog/shared/widgets/app_button.dart';
import 'package:workoutlog/shared/widgets/stat_tile.dart';
import 'package:workoutlog/shared/widgets/typed_time_dialog.dart';

import '../helpers/date_time_pickers.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// Phase T8: the Cardio area end to end (CARDIO-1 to CARDIO-14).
typedef Env = ({
  TestRepos r,
  ProviderContainer container,
  Exercise stairs,
  Exercise tread,
  Exercise bench,
});

/// Stairmaster (Level, Calories, custom Floors) with one finished session
/// on Sun 11 Oct 2026 18:05 (25:00, 8, 280, 52); Treadmill (Speed,
/// Incline) never logged; the strength exercise Bench Press. Now is Mon
/// 12 Oct 2026 17:00.
Future<Env> open(
  WidgetTester tester, {
  String Function(Env e)? route,
  Future<void> Function(TestRepos r, Exercise stairs, Exercise tread)? setup,
}) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final data = (await tester.runAsync(() async {
    await r.settings.setAutoStartRestTimer(false);
    final bench = await r.exercises.create(name: 'Bench Press');
    final stairs = await r.exercises.create(
      name: 'Stairmaster',
      type: ExerciseType.cardio,
      cardioFields: const [
        CardioFieldSpec.preset(CardioPreset.level),
        CardioFieldSpec.preset(CardioPreset.calories),
        CardioFieldSpec.custom(name: 'Floors', unit: 'floors', step: 1),
      ],
    );
    final tread = await r.exercises.create(
      name: 'Treadmill',
      type: ExerciseType.cardio,
      cardioFields: const [
        CardioFieldSpec.preset(CardioPreset.speed),
        CardioFieldSpec.preset(CardioPreset.incline),
      ],
    );
    final f = await fieldIds(r, stairs);
    final yesterday = ZonedInstant.fromDateTime(DateTime(2026, 10, 11, 18, 5));
    final d = await r.entries.saveCardioDraft(
      exerciseId: stairs.id,
      data: CardioData(
        durationSeconds: 1500,
        values: {f['level']!: 8, f['calories']!: 280, f['Floors']!: 52},
      ),
      performedAt: yesterday,
    );
    // Finished when it was done (a run started today must not count it).
    clock.set(DateTime(2026, 10, 11, 18, 30));
    await r.entries.finishDraft(d.entry.id);
    clock.set(DateTime(2026, 10, 12, 17));
    await setup?.call(r, stairs, tread);
    return (stairs: stairs, tread: tread, bench: bench);
  }))!;
  final container = await pumpApp(tester, db: r.db, clock: clock);
  final env = (
    r: r,
    container: container,
    stairs: data.stairs,
    tread: data.tread,
    bench: data.bench,
  );
  container.read(routerProvider).go(route?.call(env) ?? Routes.cardio);
  await settle(tester);
  return env;
}

/// Field ids by preset name or custom name.
Future<Map<String, String>> fieldIds(TestRepos r, Exercise x) async => {
  for (final f in await r.cardioFields.fields(x.id))
    f.preset?.name ?? f.name!: f.id,
};

/// A text field of the whole session sheet (INT-5, board 158).
Finder sheetField(int i) => find
    .descendant(
      of: find.byType(AppBottomSheet),
      matching: find.byType(TextField),
    )
    .at(i);

/// Every value a session holds: its intervals' and its whole-session ones.
Set<double> allValues(EntryDetail e) => {
  for (final i in e.cardioIntervals) ...i.values.values,
  ...e.cardioValues.values,
};

Future<void> go(WidgetTester tester, Env env, String location) async {
  env.container.read(routerProvider).go(location);
  await settle(tester);
}

String location(Env env) =>
    env.container.read(routerProvider).state.uri.toString();

Future<EntryDetail?> draftOf(WidgetTester tester, Env env, Exercise x) =>
    db(tester, () => env.r.entries.draftFor(x.id));

AppButton finishButton(WidgetTester tester) => tester.widget<AppButton>(
  find.widgetWithText(AppButton, Strings.finishSession),
);

Future<void> tapLabel(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await settle(tester);
}

/// Types [text] into the open value dialog and saves it.
Future<void> typeInDialog(WidgetTester tester, String text) async {
  await tester.enterText(
    find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)),
    text,
  );
  await tester.tap(
    find.descendant(of: find.byType(Dialog), matching: find.text(Strings.save)),
  );
  await settle(tester);
}

void main() {
  testWidgets('Cardio list (45): last session and its duration; never in '
      'Exercises (CARDIO-1, CARDIO-2)', (tester) async {
    final env = await open(tester);
    expect(find.text('Stairmaster'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text(Strings.lastSession), findsOneWidget);
    expect(find.text('Treadmill'), findsOneWidget);
    expect(find.text(Strings.noSessionsYet), findsOneWidget);
    // Newest session first, never-logged after.
    expect(
      tester.getTopLeft(find.text('Stairmaster')).dy,
      lessThan(tester.getTopLeft(find.text('Treadmill')).dy),
    );
    await go(tester, env, Routes.exercises);
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('Stairmaster'), findsNothing);
    expect(find.text('Treadmill'), findsNothing);
  });

  testWidgets('the search line filters by name, no category picker '
      '(FIX-35a, FIX-35b)', (tester) async {
    await open(tester);
    expect(find.text(Strings.searchCardio), findsOneWidget);
    expect(find.bySemanticsLabel(Strings.filterCardio), findsOneWidget);
    expect(find.byType(CategoryFilterPill), findsNothing);
    await tester.enterText(find.byType(TextField), 'STAIR');
    await tester.pump();
    expect(find.text('Stairmaster'), findsOneWidget);
    expect(find.text('Treadmill'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('Stairmaster'), findsNothing);
    expect(find.text(Strings.cardioNoMatch), findsOneWidget);
    // The + stays: there are activities, only none match.
    expect(find.byTooltip(Strings.newCardioActivity), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.text('Treadmill'), findsOneWidget);
  });

  testWidgets('empty state (46) and New cardio activity (47) with a custom '
      'field', (tester) async {
    useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final container = await pumpApp(tester, db: r.db, clock: clock);
    container.read(routerProvider).go(Routes.cardio);
    await settle(tester);
    expect(find.text(Strings.cardioEmptyTitle), findsOneWidget);
    expect(find.text(Strings.cardioEmptyBody), findsOneWidget);
    // No search line on the empty page (FIX-35c).
    expect(find.text(Strings.searchCardio), findsNothing);

    await tester.tap(find.text(Strings.addCardioActivity));
    await settle(tester);
    expect(find.text(Strings.newCardioActivity), findsOneWidget);
    expect(find.bySemanticsLabel(Strings.durationAlwaysLogged), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Stairmaster');
    await tester.tap(find.text('Level'));
    await tester.tap(find.text('Calories'));
    await tester.tap(find.text(Strings.addCustomField));
    await settle(tester);
    expect(find.text(Strings.customFieldTitle), findsOneWidget);
    // A new field has no Hide field yet.
    expect(find.text(Strings.hideField), findsNothing);
    final sheetFields = find.byType(TextField);
    await tester.enterText(sheetFields.at(1), 'Floors');
    await tester.enterText(sheetFields.at(2), 'floors');
    await tester.tap(find.text(Strings.save).last);
    await settle(tester);
    expect(find.text(Strings.customFieldTitle), findsNothing);
    expect(find.text('Floors'), findsOneWidget);
    await tester.tap(find.text(Strings.save));
    await settle(tester);

    final created = (await db(
      tester,
      () => r.exercises.watchCardioSummaries(hidden: false).first,
    )).single;
    expect(created.exercise.name, 'Stairmaster');
    expect(created.exercise.categoryId, isNull);
    final fields = await db(
      tester,
      () => r.cardioFields.fields(created.exercise.id),
    );
    expect(
      [for (final f in fields) f.preset?.name ?? f.name],
      ['level', 'calories', 'Floors'],
    );
    expect(fields.last.unit, 'floors');
    expect(fields.last.step, 1);
    expect(find.text('Stairmaster'), findsOneWidget);
    expect(find.text(Strings.noSessionsYet), findsOneWidget);
  });

  testWidgets('names are unique across exercises and cardio (CARDIO-13)', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    // The sheet's name field, not the list's search line under it.
    await tester.enterText(
      find
          .descendant(
            of: find.byType(AppBottomSheet),
            matching: find.byType(TextField),
          )
          .first,
      'bench press',
    );
    await tester.tap(find.text(Strings.save));
    await settle(tester);
    expect(find.text(Strings.duplicateName(hidden: false)), findsOneWidget);
  });

  testWidgets('Log (29): prefill from the last session; Finish saves it and '
      'Home shows its rows (CARDIO-5, CARDIO-6, CARDIO-11)', (tester) async {
    final env = await open(
      tester,
      route: (e) => Routes.cardioActivity(e.stairs.id),
    );
    expect(find.text('Duration'), findsWidgets);
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Level'), findsOneWidget);
    // Calories counts for the whole session (INT-6): not a Log card.
    expect(find.text('Calories (kcal)'), findsNothing);
    expect(find.text('Floors (floors)'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('52'), findsOneWidget);
    // No rest timer, no Add set.
    expect(find.text(Strings.addSet), findsNothing);
    expect(find.bySemanticsLabel(Strings.startRestTimer), findsNothing);
    // Opening the page never creates a draft.
    expect(await draftOf(tester, env, env.stairs), isNull);

    await tester.tap(find.text(Strings.finishSession));
    await settle(tester);
    // Nothing added: the cards are the one interval; Calories in the sheet
    // (INT-4, INT-5).
    expect(find.text(Strings.wholeSession), findsOneWidget);
    await tester.enterText(sheetField(0), '280');
    await tester.tap(find.text(Strings.saveSession));
    await settle(tester);
    expect(location(env), Routes.home);
    final history = await db(
      tester,
      () => env.r.entries.watchFinishedForExercise(env.stairs.id).first,
    );
    expect(history, hasLength(2));
    expect(history.first.entry.durationSeconds, 1500);
    expect(history.first.cardioIntervals, hasLength(1));
    expect(history.first.cardioIntervals.single.values.values.toSet(), {8, 52});
    expect(history.first.cardioValues.values.toSet(), {280});
    // Home: one exercise, no sets; the card's label/value rows.
    expect(find.text('Stairmaster'), findsOneWidget);
    expect(find.text('Calories'), findsOneWidget);
    expect(find.text('280 kcal'), findsOneWidget);
    expect(find.text('52 floors'), findsOneWidget);
    // Last week and this week: the header pill reads 2 (STREAK-10).
    expect(find.text(Strings.streakPill(2)), findsOneWidget);
  });

  testWidgets('a double tap on Finish logs the session once', (tester) async {
    final env = await open(
      tester,
      route: (e) => Routes.cardioActivity(e.stairs.id),
    );
    await tester.tap(find.text(Strings.finishSession));
    await settle(tester);
    final save = find.text(Strings.saveSession);
    await tester.tap(save);
    await tester.tap(save, warnIfMissed: false);
    await settle(tester);
    final history = await db(
      tester,
      () => env.r.entries.watchFinishedForExercise(env.stairs.id).first,
    );
    expect(history, hasLength(2)); // the seeded one and this one
    expect(await draftOf(tester, env, env.stairs), isNull);
  });

  testWidgets('a draft exists from 1 s; back to 00:00 removes it; Finish '
      'needs 1 s (CARDIO-7)', (tester) async {
    final env = await open(
      tester,
      route: (e) => Routes.cardioActivity(e.tread.id),
    );
    expect(find.text('00:00'), findsOneWidget);
    expect(find.text(Strings.noValue), findsNWidgets(2));
    expect(finishButton(tester).onPressed, isNull);

    await tapLabel(tester, Strings.increaseDuration);
    expect(find.text('01:00'), findsOneWidget);
    expect(finishButton(tester).onPressed, isNotNull);
    expect((await draftOf(tester, env, env.tread))?.entry.durationSeconds, 60);

    // Plus on an empty field starts at one step (Speed: 0.5).
    await tapLabel(tester, Strings.increaseField('Speed'));
    expect(find.text('0.5'), findsOneWidget);
    final f = await db(tester, () => fieldIds(env.r, env.tread));
    expect(
      (await draftOf(tester, env, env.tread))?.cardioValues[f['speed']],
      0.5,
    );

    await tapLabel(tester, Strings.decreaseDuration);
    expect(find.text('00:00'), findsOneWidget);
    expect(finishButton(tester).onPressed, isNull);
    expect(await draftOf(tester, env, env.tread), isNull);
  });

  testWidgets('typing a duration and values; empty clears a field '
      '(CARDIO-5, CARDIO-6)', (tester) async {
    final env = await open(
      tester,
      route: (e) => Routes.cardioActivity(e.tread.id),
    );
    // Since sprint 8 the Duration card opens the typed-time pop-up (POP-5):
    // min and sec fields, minutes above 59.
    Future<void> typeTime(String min, String sec) async {
      final fields = find.descendant(
        of: find.byType(TypedTimeDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), min);
      await tester.enterText(fields.at(1), sec);
      await tester.tap(find.text(Strings.save));
      await settle(tester);
    }

    await tapLabel(tester, Strings.typeValue('Duration 00:00'));
    await typeTime('65', '7');
    expect(find.text('1:05:07'), findsOneWidget);

    await tapLabel(tester, Strings.typeValue('Speed (km/h) –'));
    await typeInDialog(tester, '8,5');
    expect(find.text('8.5'), findsOneWidget);
    final f = await db(tester, () => fieldIds(env.r, env.tread));
    var draft = await draftOf(tester, env, env.tread);
    expect(draft?.entry.durationSeconds, 3907);
    expect(draft?.cardioValues[f['speed']], 8.5);

    // Seconds above 59 carry into the minutes (POP-2).
    await tapLabel(tester, Strings.typeValue('Duration 1:05:07'));
    await typeTime('5', '75');
    expect(find.text('06:15'), findsOneWidget);

    await tapLabel(tester, Strings.typeValue('Speed (km/h) 8.5'));
    await typeInDialog(tester, '');
    draft = await draftOf(tester, env, env.tread);
    expect(draft?.cardioValues.containsKey(f['speed']), isFalse);
  });

  testWidgets('Home banner and Unfinished sheet for a cardio draft; Resume '
      'opens the activity (CARDIO-7)', (tester) async {
    final env = await open(
      tester,
      route: (_) => Routes.home,
      setup: (r, stairs, _) async {
        final f = await fieldIds(r, stairs);
        await r.entries.saveCardioDraft(
          exerciseId: stairs.id,
          data: CardioData(durationSeconds: 600, values: {f['level']!: 4}),
          performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 16)),
        );
      },
    );
    expect(
      find.text(Strings.draftBannerTitle('Stairmaster · 10:00')),
      findsOneWidget,
    );
    expect(find.textContaining('expires in'), findsOneWidget);
    await tester.tap(
      find.text(Strings.draftBannerTitle('Stairmaster · 10:00')),
    );
    await settle(tester);
    Finder inSheet(String text) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(text),
    );
    expect(inSheet(Strings.unfinishedCardio), findsOneWidget);
    expect(inSheet('Stairmaster · 10:00'), findsOneWidget);
    // Values only; the duration is in the title.
    expect(inSheet('Level'), findsOneWidget);
    expect(inSheet('4'), findsOneWidget);
    expect(inSheet('Duration'), findsNothing);
    expect(inSheet('Calories'), findsNothing);
    await tester.tap(find.text(Strings.resume));
    await settle(tester);
    expect(location(env), Routes.cardioActivity(env.stairs.id));
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('History: stacked rows, a hidden field keeps its value; Edit '
      'session saves and deletes (CARDIO-4, CARDIO-8)', (tester) async {
    final env = await open(
      tester,
      route: (e) => Routes.cardioActivity(e.stairs.id),
      setup: (r, stairs, _) => r.cardioFields.setPresetEnabled(
        stairs.id,
        CardioPreset.calories,
        enabled: false,
      ),
    );
    // Hidden: gone from the Log screen.
    expect(find.text('Calories (kcal)'), findsNothing);
    await tester.tap(find.text(Strings.tabHistory));
    await settle(tester);
    expect(find.text('Sun, 11 Oct 2026'), findsOneWidget);
    for (final t in ['Duration', 'Level', 'Calories', 'Floors']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('280 kcal'), findsOneWidget);
    expect(find.text('52 floors'), findsOneWidget);

    await tapLabel(tester, Strings.editSession);
    expect(find.text(Strings.titleEditSession), findsOneWidget);
    expect(find.text('Calories (kcal)'), findsOneWidget);
    // An old session reads as one interval (INT-12); its duration opens the
    // typed-time pop-up (POP-5).
    await tapLabel(tester, Strings.intervalDurationField(1));
    final time = find.descendant(
      of: find.byType(TypedTimeDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(time.at(0), '30');
    await tester.enterText(time.at(1), '0');
    await tester.tap(find.text(Strings.save));
    await settle(tester);
    await tester.tap(find.text(Strings.saveChanges));
    await settle(tester);
    var history = await db(
      tester,
      () => env.r.entries.watchFinishedForExercise(env.stairs.id).first,
    );
    expect(history.single.entry.durationSeconds, 1800);
    expect(allValues(history.single), {8, 280, 52});
    expect(find.text('30:00'), findsOneWidget);

    await tapLabel(tester, Strings.editSession);
    await tester.tap(find.text(Strings.deleteSession));
    await settle(tester);
    expect(
      find.text(
        Strings.deleteCardioSessionBody('Stairmaster', 'Sun, 11 Oct 2026'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text(Strings.delete));
    await settle(tester);
    history = await db(
      tester,
      () => env.r.entries.watchFinishedForExercise(env.stairs.id).first,
    );
    expect(history, isEmpty);
  });

  testWidgets('Graph: Duration plus each visible field; Best and Sessions '
      '(CARDIO-9)', (tester) async {
    await open(tester, route: (e) => Routes.cardioActivity(e.stairs.id));
    await tester.tap(find.text(Strings.tabGraph));
    await settle(tester);
    for (final chip in ['Duration', 'Level', 'Calories', 'Floors']) {
      expect(find.text(chip), findsOneWidget, reason: chip);
    }
    expect(find.text('25 min'), findsOneWidget);
    await tester.tap(find.text('Calories'));
    await settle(tester);
    expect(find.text('280 kcal'), findsOneWidget);
    await tester.tap(find.text('Floors'));
    await settle(tester);
    expect(find.text('52 floors'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
  });

  testWidgets('date/time button: a time picked before the draft stamps it; '
      'the dot shows; no Reset while unchanged; with a draft "Reset to '
      'start" (LOG-11, LOG-12, DT-2)', (tester) async {
    final env = await open(
      tester,
      route: (e) => Routes.cardioActivity(e.tread.id),
    );
    expect(dateTimeChangedDot, findsNothing);
    await openDateTimeModal(tester);
    expect(find.text(Strings.dateTimeTitle), findsOneWidget);
    expect(find.text(Strings.resetToNow), findsNothing);
    await pickTime(tester, '17:00', 9, 0);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text(Strings.resetToNow), findsOneWidget);
    await tester.tap(find.text(Strings.done));
    await settle(tester);
    expect(dateTimeChangedDot, findsOneWidget);
    // Opening and picking a time creates no draft.
    expect(await draftOf(tester, env, env.tread), isNull);

    await tapLabel(tester, Strings.increaseDuration);
    final draft = (await draftOf(tester, env, env.tread))!;
    expect(draft.entry.durationSeconds, 60);
    expect(
      draft.entry.performedAt.wallClock,
      DateTime.utc(2026, 10, 12, 9),
      reason: 'the picked time, not now',
    );
    expect(dateTimeChangedDot, findsOneWidget);

    // With a draft, Reset goes back to its start (DT-1, DT-2).
    await openDateTimeModal(tester);
    expect(find.text(Strings.resetToNow), findsNothing);
    await tester.tap(find.text(Strings.resetToStart));
    await tester.pump();
    expect(find.text('17:00'), findsOneWidget);
    expect(find.text(Strings.resetToStart), findsNothing);
    await tester.tap(find.text(Strings.done));
    await settle(tester);
    expect(dateTimeChangedDot, findsNothing);
  });

  testWidgets('date/time button: an unchanged session is stamped now and '
      'not marked', (tester) async {
    final env = await open(
      tester,
      route: (e) => Routes.cardioActivity(e.tread.id),
    );
    await openDateTimeModal(tester);
    await tester.tap(find.text(Strings.done));
    await settle(tester);
    await tapLabel(tester, Strings.increaseDuration);
    final draft = (await draftOf(tester, env, env.tread))!;
    expect(draft.entry.performedAt.utcMillis, draft.entry.createdAtMillis);
    expect(dateTimeChangedDot, findsNothing);
  });

  testWidgets('Graph: Best and Sessions show their values; an activity '
      'without sessions shows no data (CARDIO-9, GRAPH-7)', (tester) async {
    final env = await open(
      tester,
      route: (e) => Routes.cardioActivity(e.stairs.id),
    );
    await tester.tap(find.text(Strings.tabGraph));
    await settle(tester);
    Finder tile(String label) =>
        find.ancestor(of: find.text(label), matching: find.byType(StatTile));
    void expectTile(String label, String value) => expect(
      find.descendant(of: tile(label), matching: find.text(value)),
      findsOneWidget,
      reason: label,
    );
    expectTile(Strings.statBest, '25 min');
    expectTile(Strings.statSessions, '1');
    expect(find.text(Strings.noData), findsNothing);
    await tester.tap(find.text('Level'));
    await settle(tester);
    expectTile(Strings.statBest, '8');

    await go(tester, env, Routes.cardioActivity(env.tread.id));
    await tester.tap(find.text(Strings.tabGraph));
    await settle(tester);
    expect(find.text(Strings.noData), findsOneWidget);
    expect(find.text(Strings.cardioNoDataBody), findsOneWidget);
    expectTile(Strings.statBest, Strings.noValue);
    expectTile(Strings.statSessions, '0');
  });

  testWidgets('History card: Duration, then fields in position order, a '
      'hidden field with a value in its place (CARDIO-8)', (tester) async {
    await open(
      tester,
      route: (e) => Routes.cardioActivity(e.stairs.id),
      setup: (r, stairs, _) => r.cardioFields.setPresetEnabled(
        stairs.id,
        CardioPreset.calories,
        enabled: false,
      ),
    );
    await tester.tap(find.text(Strings.tabHistory));
    await settle(tester);
    final ys = [
      for (final t in ['Duration', 'Level', 'Calories', 'Floors'])
        tester.getTopLeft(find.text(t)).dy,
    ];
    expect([...ys]..sort(), ys);
    expect(ys.toSet(), hasLength(4), reason: 'stacked, one per row');
  });

  testWidgets('Edit cardio activity: names swapped between custom fields in '
      'one save (regression: applyChanges)', (tester) async {
    late String steps;
    final env = await open(
      tester,
      route: (e) => Routes.cardioActivity(e.stairs.id),
      setup: (r, stairs, _) async {
        steps = (await r.cardioFields.addCustom(
          stairs.id,
          name: 'Steps',
          step: 1,
        )).id;
      },
    );
    final floors = (await db(
      tester,
      () => fieldIds(env.r, env.stairs),
    ))['Floors']!;
    await tapLabel(tester, Strings.editCardio);
    Future<void> rename(String from, String to) async {
      await tapLabel(tester, Strings.editCustomField(from));
      expect(find.text(Strings.customFieldTitle), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, from), to);
      await tester.tap(find.text(Strings.save));
      await settle(tester);
      expect(find.text(Strings.customFieldTitle), findsNothing, reason: to);
    }

    await rename('Floors', 'X');
    await rename('Steps', 'Floors');
    await rename('X', 'Steps');
    await tester.tap(find.text(Strings.saveChanges));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text(Strings.cardioFieldsNotSaved), findsNothing);
    expect(location(env), Routes.cardioActivity(env.stairs.id));

    final fields = await db(
      tester,
      () => env.r.cardioFields.fields(env.stairs.id),
    );
    final byId = {for (final f in fields) f.id: f};
    expect(byId[floors]!.name, 'Steps');
    expect(byId[steps]!.name, 'Floors');
    expect(byId[floors]!.unit, 'floors', reason: 'only the name moved');
  });

  testWidgets('notes typed on the cardio Log are kept on the finished '
      'session', (tester) async {
    final env = await open(
      tester,
      route: (e) => Routes.cardioActivity(e.stairs.id),
    );
    // Since Y6 the note is behind the THIS SESSION row's button (board 155).
    await tapLabel(tester, Strings.addNote);
    await tester.enterText(
      find.descendant(
        of: find.byType(AppBottomSheet),
        matching: find.byType(TextField),
      ),
      'Felt strong',
    );
    await tester.tap(find.text(Strings.save));
    await settle(tester);
    await tester.tap(find.text(Strings.finishSession));
    await settle(tester);
    await tester.tap(find.text(Strings.saveSession));
    await settle(tester);
    expect(location(env), Routes.home);
    final history = await db(
      tester,
      () => env.r.entries.watchFinishedForExercise(env.stairs.id).first,
    );
    expect(history, hasLength(2));
    expect(history.first.entry.notes, 'Felt strong');
    expect(history.first.entry.durationSeconds, 1500);
  });

  testWidgets('Edit cardio activity (30): presets, custom fields, Save; Hide '
      'activity and restore from Hidden items (CARDIO-10, CARDIO-13)', (
    tester,
  ) async {
    final env = await open(
      tester,
      route: (e) => Routes.cardioActivity(e.stairs.id),
    );
    await tapLabel(tester, Strings.editCardio);
    expect(find.text(Strings.titleEditCardio), findsOneWidget);
    // No Type row (CLN-1), and no Count or Use weight (TIME-1 (sprint 8)).
    expect(find.text('Type'), findsNothing);
    expect(find.text(Strings.fieldCount), findsNothing);
    expect(find.text(Strings.useWeight), findsNothing);
    expect(find.text(Strings.fieldCategoryOptional), findsNothing);
    expect(find.text(Strings.fieldRestTime), findsNothing);

    await tester.tap(find.text('Level')); // off
    await tester.tap(find.text('Heart rate')); // on
    await tapLabel(tester, Strings.editCustomField('Floors'));
    expect(find.text(Strings.hideField), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'floors'), 'fl');
    await tester.tap(find.text('5'));
    await tester.tap(find.text(Strings.save));
    await settle(tester);
    await tester.tap(find.text(Strings.addCustomField));
    await settle(tester);
    await tester.enterText(find.byType(TextField).at(1), 'Watts');
    await tester.tap(find.text(Strings.save));
    await settle(tester);
    // Nothing is written before Save changes.
    var fields = await db(
      tester,
      () => env.r.cardioFields.fields(env.stairs.id),
    );
    expect(fields, hasLength(3));
    await tester.tap(find.text(Strings.saveChanges));
    await settle(tester);

    fields = await db(tester, () => env.r.cardioFields.fields(env.stairs.id));
    final byKey = {for (final f in fields) f.preset?.name ?? f.name!: f};
    expect(byKey['level']!.hidden, isTrue);
    expect(byKey['heart']!.hidden, isFalse);
    expect(byKey['Floors']!.unit, 'fl');
    expect(byKey['Floors']!.step, 5);
    expect(byKey['Watts']!.hidden, isFalse);
    // Back on the Log screen: Level gone, Watts there; Heart rate counts for
    // the whole session (INT-6), so it is not a Log card.
    expect(find.text('Level'), findsNothing);
    expect(find.text('Heart rate (bpm)'), findsNothing);
    expect(find.text('Watts'), findsOneWidget);
    expect(find.text('Floors (fl)'), findsOneWidget);

    await tapLabel(tester, Strings.editCardio);
    await tester.tap(find.text(Strings.hideActivity));
    await settle(tester);
    expect(find.text(Strings.hideActivityBody), findsOneWidget);
    await tester.tap(find.text(Strings.hide));
    await settle(tester);
    expect(location(env), Routes.cardio);
    expect(find.text('Stairmaster'), findsNothing);

    await go(tester, env, Routes.settingsHidden);
    expect(find.text('Stairmaster'), findsOneWidget);
    expect(
      find.text(
        [
          Strings.cardioTag,
          Strings.lastLogged('11 Oct 2026'),
        ].join(Strings.metaSeparator),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text(Strings.restore));
    await settle(tester);
    await go(tester, env, Routes.cardio);
    expect(find.text('Stairmaster'), findsOneWidget);
  });

  testWidgets('routine picker: the built-in Cardio chip (FIX-30)', (
    tester,
  ) async {
    await open(
      tester,
      route: (_) => Routes.newRoutine,
      setup: (r, _, _) async {
        final chest = await r.categories.create('Chest');
        await r.exercises.create(name: 'Dips', categoryId: chest.id);
      },
    );
    await tester.tap(find.text(Strings.addExercises));
    await settle(tester);
    Finder inPicker(String text) => find.descendant(
      of: find.byType(ExercisePickerSheet),
      matching: find.text(text),
    );
    final exercisesLabel = inPicker(Strings.pickExercises.toUpperCase());
    final cardioLabel = inPicker(Strings.pickCardio.toUpperCase());
    expect(inPicker(Strings.pickToRoutine('')), findsOneWidget);

    // All, Cardio, then the categories.
    final all = inPicker(Strings.filterAll);
    final cardioChip = inPicker(Strings.pickCardio);
    final chest = inPicker('Chest');
    expect(
      tester.getTopLeft(all).dx,
      lessThan(tester.getTopLeft(cardioChip).dx),
    );
    expect(
      tester.getTopLeft(cardioChip).dx,
      lessThan(tester.getTopLeft(chest).dx),
    );
    // The last top set or duration (wireframes 55, 56).
    expect(inPicker('Cardio · last 25:00'), findsOneWidget);
    expect(inPicker('Cardio · never logged'), findsOneWidget);
    expect(inPicker('Chest · never logged'), findsOneWidget);
    expect(exercisesLabel, findsOneWidget);
    expect(cardioLabel, findsOneWidget);

    // Cardio only, without group labels.
    await tester.tap(cardioChip);
    await tester.pump();
    expect(inPicker('Bench Press'), findsNothing);
    expect(inPicker('Dips'), findsNothing);
    expect(inPicker('Stairmaster'), findsOneWidget);
    expect(inPicker('Treadmill'), findsOneWidget);
    expect(exercisesLabel, findsNothing);
    expect(cardioLabel, findsNothing);

    // A category chip hides cardio.
    await tester.tap(chest);
    await tester.pump();
    expect(inPicker('Dips'), findsOneWidget);
    expect(inPicker('Bench Press'), findsNothing);
    expect(inPicker('Stairmaster'), findsNothing);
    expect(exercisesLabel, findsNothing);
    expect(cardioLabel, findsNothing);

    // Pick from the Cardio chip; the choice survives a chip change.
    await tester.tap(cardioChip);
    await tester.pump();
    await tester.tap(inPicker('Stairmaster'));
    await tester.tap(all);
    await tester.pump();
    await tester.tap(inPicker('Dips'));
    await tester.pump();
    await tester.tap(inPicker(Strings.pickCount(2)));
    await settle(tester);
    expect(find.byType(ExercisePickerSheet), findsNothing);
    expect(find.text('Stairmaster'), findsOneWidget);
    expect(find.text('Dips'), findsOneWidget);
  });

  testWidgets('routines: the picker has a Cardio group; in a run the header '
      'shows the routine and Finish goes on (CARDIO-12, Q48)', (tester) async {
    final env = await open(tester, route: (_) => Routes.newRoutine);
    await tester.tap(find.text(Strings.addExercises));
    await settle(tester);
    Finder inPicker(String text) => find.descendant(
      of: find.byType(ExercisePickerSheet),
      matching: find.text(text),
    );
    expect(inPicker(Strings.pickExercises.toUpperCase()), findsOneWidget);
    expect(inPicker(Strings.pickCardio.toUpperCase()), findsOneWidget);
    expect(inPicker('Treadmill'), findsOneWidget);
    expect(inPicker('Stairmaster'), findsOneWidget);
    // Cardio comes after the exercises.
    expect(
      tester.getTopLeft(inPicker('Bench Press')).dy,
      lessThan(tester.getTopLeft(inPicker('Stairmaster')).dy),
    );
    await tester.tap(find.text(Strings.cancel));
    await settle(tester);

    final routine = await db(
      tester,
      () => env.r.routines.create(
        name: 'Mixed',
        exerciseIds: [env.bench.id, env.stairs.id],
      ),
    );
    await db(
      tester,
      () => env.r.runs.start(
        routine.id,
        at: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 16, 30)),
      ),
    );
    await go(tester, env, Routes.routineRun);
    expect(find.text(Strings.lastDuration('25:00')), findsOneWidget);
    // Nothing done or in progress yet: Discard.
    expect(find.text(Strings.discardWorkout), findsOneWidget);

    env.container
        .read(routerProvider)
        .push<void>(Routes.exerciseInRun(env.stairs.id))
        .ignore();
    await settle(tester);
    // LOG-2 (sprint 5) on the cardio page too (Q48): the routine line in
    // the header, no strip.
    expect(find.text(Strings.runPosition('Mixed', 2, 2)), findsOneWidget);
    expect(find.textContaining('Next:'), findsNothing);
    await tapLabel(tester, Strings.increaseDuration);
    // A cardio draft is in progress: the run no longer offers Discard.
    final active = await db(tester, env.r.runs.active);
    expect(active!.draftDurations, {env.stairs.id: 1560});

    await tester.tap(find.text(Strings.finishSession));
    await settle(tester);
    await tester.tap(find.text(Strings.saveSession));
    await settle(tester);
    // D44: the next item to do is Bench Press (before it in the run).
    expect(location(env), Routes.exerciseInRun(env.bench.id));
    final after = await db(tester, env.r.runs.active);
    expect(after!.done, {env.stairs.id});
    expect(after.doneDurations, {env.stairs.id: 1560});
  });

  testWidgets('drawer and pager: Cardio between Exercises and Routines '
      '(CARDIO-1, NAV-11)', (tester) async {
    final env = await open(tester, route: (_) => Routes.home);
    expect(
      [for (final p in mainPages) p.route],
      [
        Routes.home,
        Routes.exercises,
        Routes.cardio,
        Routes.routines,
        Routes.tools,
      ],
    );
    await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
    await settle(tester);
    final exercises = tester.getTopLeft(find.text(Strings.navExercises).last);
    final cardio = tester.getTopLeft(find.text(Strings.navCardio).last);
    final routines = tester.getTopLeft(find.text(Strings.navRoutines).last);
    expect(exercises.dy, lessThan(cardio.dy));
    expect(cardio.dy, lessThan(routines.dy));
    await tester.tap(find.text(Strings.navCardio).last);
    await settle(tester);
    expect(location(env), Routes.cardio);
    expect(find.text('Stairmaster'), findsOneWidget);
  });

  testWidgets('Distance and speed in Settings; mi shows mph and mi '
      '(CARDIO-14)', (tester) async {
    final env = await open(tester, route: (_) => Routes.settings);
    expect(find.text(Strings.settingsDistance), findsOneWidget);
    await tester.tap(find.text(Strings.unitMi));
    await settle(tester);
    expect(
      (await db(tester, env.r.settings.load)).distanceUnit,
      DistanceUnit.mi,
    );
    await go(tester, env, Routes.cardioActivity(env.tread.id));
    expect(find.text('Speed (mph)'), findsOneWidget);
    expect(find.text('Incline (%)'), findsOneWidget);
  });

  testWidgets('opened on History (RATE-11), a field turned on before the Log '
      'was first shown still gets its card', (tester) async {
    final env = await open(
      tester,
      route: (e) => Routes.exerciseHistory(e.tread.id),
    );
    expect(find.text(Strings.finishSession), findsNothing);
    await tester.tap(find.text(Strings.tabGraph));
    await settle(tester);
    await db(
      tester,
      () => env.r.cardioFields.setPresetEnabled(
        env.tread.id,
        CardioPreset.level,
        enabled: true,
      ),
    );
    await settle(tester);
    await tester.tap(find.text(Strings.tabLog));
    await settle(tester);
    expect(find.text('Incline (%)'), findsOneWidget);
    expect(find.text('Level'), findsOneWidget);
  });
}
