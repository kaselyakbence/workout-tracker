import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/rest_timer.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';
import 'package:workoutlog/shared/widgets/app_button.dart';
import 'package:workoutlog/shared/widgets/warning_line.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// Phase Y6: cardio intervals on the Log, the Whole session sheet, the
/// History Intervals row and the custom field scope (INT-1 to INT-12,
/// WARN-7; boards 155 to 163).
typedef Env = ({TestRepos r, Exercise x, Map<String, String> f});

const _stairs = [
  CardioFieldSpec.preset(CardioPreset.level),
  CardioFieldSpec.preset(CardioPreset.calories),
];

/// [fields] on a cardio activity "Stairmaster" with one old session on Sun
/// 11 Oct 2026, 18:05 (25:00, Level 8, 280 kcal; no intervals), opened on
/// [tab] of its page. Now is Mon 12 Oct 2026, 17:00.
Future<Env> open(
  WidgetTester tester, {
  List<CardioFieldSpec> fields = _stairs,
  Future<void> Function(TestRepos r, Exercise x, Map<String, String> f)? setup,
  String? route,
}) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  final env = (await tester.runAsync(() async {
    final x = await r.exercises.create(
      name: 'Stairmaster',
      type: ExerciseType.cardio,
      cardioFields: fields,
    );
    final f = {
      for (final c in await r.cardioFields.fields(x.id))
        c.preset?.name ?? c.name!: c.id,
    };
    final d = await r.entries.saveCardioDraft(
      exerciseId: x.id,
      data: CardioData(
        durationSeconds: 1500,
        values: {
          if (f['level'] != null) f['level']!: 8,
          if (f['calories'] != null) f['calories']!: 280,
        },
      ),
      performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 11, 18, 5)),
    );
    clock.set(DateTime(2026, 10, 11, 18, 30));
    await r.entries.finishDraft(d.entry.id);
    clock.set(DateTime(2026, 10, 12, 17));
    await setup?.call(r, x, f);
    return (r: r, x: x, f: f);
  }))!;
  await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    location: route ?? Routes.exercise(env.x.id),
  );
  await settle(tester);
  return env;
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await settle(tester);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await settle(tester);
}

Future<EntryDetail?> draft(WidgetTester tester, Env env) =>
    db(tester, () => env.r.entries.draftFor(env.x.id));

Future<List<EntryDetail>> finished(WidgetTester tester, Env env) =>
    db(tester, () => env.r.entries.watchFinishedForExercise(env.x.id).first);

Finder inSheet(Finder f) =>
    find.descendant(of: find.byType(AppBottomSheet), matching: f);

CardioInterval iv(int seconds, Map<String, double> values) =>
    CardioInterval(durationSeconds: seconds, values: values);

void main() {
  testWidgets('no rest timer: Add interval and Finish session never start '
      'one, even with auto-start on (INT-11)', (tester) async {
    final env = await open(
      tester,
      fields: const [CardioFieldSpec.preset(CardioPreset.level)],
      setup: (r, _, _) => r.settings.setAutoStartRestTimer(true),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.text(Strings.addInterval)),
    );
    RestTimerStatus status() => container.read(restTimerProvider).status;
    await tapText(tester, Strings.addInterval);
    await tapText(tester, Strings.addInterval);
    expect(status(), RestTimerStatus.idle);
    await tapText(tester, Strings.finishSession);
    expect(status(), RestTimerStatus.idle);
    expect(await finished(tester, env), hasLength(2));
  });

  testWidgets('Add interval, edit it with Save interval N, remove it; the '
      'draft holds the list (boards 155 to 157, INT-2, INT-3, INT-10)', (
    tester,
  ) async {
    final env = await open(tester);
    // The cards start from the last interval (an old session is one).
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Calories (kcal)'), findsNothing);
    expect(find.text(Strings.intervalsSummary(0, '')), findsOneWidget);
    expect(find.text(Strings.noIntervalsBody), findsOneWidget);
    expect(await draft(tester, env), isNull);

    await tapText(tester, Strings.addInterval);
    expect(find.text('25:00 · Level 8'), findsOneWidget);
    expect(find.text(Strings.intervalsSummary(1, '25:00')), findsOneWidget);
    expect(find.text(Strings.noIntervalsBody), findsNothing);

    for (var i = 0; i < 5; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.decreaseDuration));
      await tester.pump();
    }
    await tapLabel(tester, Strings.increaseField('Level'));
    await tapText(tester, Strings.addInterval);
    expect(find.text('20:00 · Level 9'), findsOneWidget);
    expect(find.text(Strings.intervalsSummary(2, '45:00')), findsOneWidget);
    var d = await draft(tester, env);
    expect(d!.entry.durationSeconds, 2700);
    expect(d.cardioIntervals.map((i) => i.durationSeconds), [1500, 1200]);

    // Editing interval 1: its values in the cards, Save interval 1.
    await tapLabel(tester, Strings.editInterval(1));
    expect(find.text(Strings.saveInterval(1)), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);
    await tapLabel(tester, Strings.increaseField('Level'));
    await tapText(tester, Strings.saveInterval(1));
    expect(find.text('25:00 · Level 9'), findsOneWidget);
    expect(find.text('20:00 · Level 9'), findsOneWidget);
    expect(find.text(Strings.addInterval), findsOneWidget);

    await tapLabel(tester, Strings.removeInterval(2));
    expect(find.text('20:00 · Level 9'), findsNothing);
    d = await draft(tester, env);
    expect(d!.cardioIntervals, [
      iv(1500, {env.f['level']!: 9}),
    ]);
    expect(d.entry.durationSeconds, 1500);
  });

  testWidgets('Finish with a list ignores the cards; the sheet asks once for '
      'the whole-session fields; Cancel keeps the draft (INT-4, INT-5)', (
    tester,
  ) async {
    final env = await open(tester);
    await tapText(tester, Strings.addInterval);
    // A changed card that is not added is ignored.
    await tapLabel(tester, Strings.increaseField('Level'));
    await tapText(tester, Strings.finishSession);
    expect(inSheet(find.text(Strings.wholeSession)), findsOneWidget);
    expect(
      inSheet(find.text(Strings.wholeSessionSubtitle(1, '25:00'))),
      findsOneWidget,
    );
    expect(inSheet(find.text('Calories (kcal)')), findsOneWidget);

    await tapText(tester, Strings.cancel);
    expect(find.byType(AppBottomSheet), findsNothing);
    expect(find.text(Strings.finishSession), findsOneWidget);
    expect(await finished(tester, env), hasLength(1));
    expect(await draft(tester, env), isNotNull);

    await tapText(tester, Strings.finishSession);
    await tester.enterText(inSheet(find.byType(TextField)), '300');
    await tapText(tester, Strings.saveSession);
    expect(find.byType(AppBottomSheet), findsNothing);
    final saved = (await finished(tester, env)).first;
    expect(saved.entry.durationSeconds, 1500);
    expect(saved.cardioIntervals, [
      iv(1500, {env.f['level']!: 8}),
    ]);
    expect(saved.cardioValues, {env.f['calories']!: 300.0});
    expect(await draft(tester, env), isNull);
  });

  testWidgets('no whole-session fields: Finish saves at once, without the '
      'sheet (INT-5)', (tester) async {
    final env = await open(
      tester,
      fields: const [CardioFieldSpec.preset(CardioPreset.level)],
    );
    await tapText(tester, Strings.addInterval);
    await tapText(tester, Strings.addInterval);
    await tester.tap(find.text(Strings.finishSession));
    await tester.pump();
    expect(find.byType(AppBottomSheet), findsNothing);
    await settle(tester);
    final saved = (await finished(tester, env)).first;
    expect(saved.cardioIntervals, hasLength(2));
    expect(saved.entry.durationSeconds, 3000);
  });

  testWidgets('WARN-7 in the sheet: the total against the usual duration; '
      'Save anyway saves (board 159)', (tester) async {
    final env = await open(
      tester,
      setup: (r, x, f) async {
        for (var i = 0; i < 3; i++) {
          final d = await r.entries.saveCardioDraft(
            exerciseId: x.id,
            data: CardioData.ofIntervals([
              iv(600, {f['level']!: 8}),
            ]),
            performedAt: at(2026, 10, 1 + i, 17),
          );
          await r.entries.finishDraft(d.entry.id);
        }
      },
    );
    // 10, 10, 10, 25 minutes: usual 10 min, unusual above 2.5 x 25 min.
    // 25:00 and 40:00 add to 65:00.
    await tapText(tester, Strings.addInterval);
    for (var i = 0; i < 15; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.increaseDuration));
      await tester.pump();
    }
    await tapText(tester, Strings.addInterval);
    expect(find.byType(WarningLine), findsNothing);
    await tapText(tester, Strings.finishSession);
    expect(
      inSheet(find.text(Strings.warnTotalLine(high: true, usual: '10 min'))),
      findsOneWidget,
    );
    expect(inSheet(find.text(Strings.saveSession)), findsNothing);
    final button = tester.widget<AppButton>(
      find.widgetWithText(AppButton, Strings.saveAnyway),
    );
    expect(button.kind, AppButtonKind.warning);
    await tapText(tester, Strings.saveAnyway);
    expect(find.byType(AppBottomSheet), findsNothing);
    expect((await finished(tester, env)).first.entry.durationSeconds, 3900);
  });

  testWidgets('History: totals and avg; the Intervals row only above one '
      'interval, opening the list (boards 160, 161, INT-7)', (tester) async {
    await open(
      tester,
      setup: (r, x, f) async {
        final d = await r.entries.saveCardioDraft(
          exerciseId: x.id,
          data: CardioData.ofIntervals(
            [
              iv(60, {f['level']!: 6}),
              iv(120, {f['level']!: 8}),
              iv(600, {f['level']!: 10}),
            ],
            values: {f['calories']!: 142},
          ),
          performedAt: at(2026, 10, 12, 14),
        );
        await r.entries.finishDraft(d.entry.id);
      },
    );
    await tapText(tester, Strings.tabHistory);
    expect(find.text('13:00'), findsOneWidget);
    expect(find.text(Strings.averageValue('9.4')), findsOneWidget);
    expect(find.text('142 kcal'), findsOneWidget);
    // The old session (one interval) has no Intervals row and no avg.
    expect(find.text('8'), findsOneWidget);
    expect(find.bySemanticsLabel(Strings.intervalsRowLabel(1)), findsNothing);
    expect(find.text('01:00 · Level 6'), findsNothing);

    await tapLabel(tester, Strings.intervalsRowLabel(3));
    expect(find.text('01:00 · Level 6'), findsOneWidget);
    expect(find.text('02:00 · Level 8'), findsOneWidget);
    expect(find.text('10:00 · Level 10'), findsOneWidget);
    await tapLabel(tester, Strings.intervalsRowLabel(3));
    expect(find.text('01:00 · Level 6'), findsNothing);
  });

  testWidgets('Edit session: interval rows, + Add interval copies the last '
      'one, × removes, Save changes keeps the total (board 162, INT-9)', (
    tester,
  ) async {
    final env = await open(tester);
    await tapText(tester, Strings.tabHistory);
    await tapLabel(tester, Strings.editSession);
    expect(find.text(Strings.titleEditSession), findsOneWidget);
    // The old session reads as one interval (INT-12).
    expect(find.text(Strings.wholeSessionCaps), findsOneWidget);
    final second = find.bySemanticsLabel(Strings.intervalDurationField(2));
    expect(second, findsNothing);
    await tapText(tester, Strings.addIntervalRow);
    expect(second, findsOneWidget);
    await tapLabel(tester, Strings.removeInterval(2));
    expect(second, findsNothing);
    await tapText(tester, Strings.addIntervalRow);
    await tapText(tester, Strings.saveChanges);
    final saved = (await finished(tester, env)).single;
    expect(saved.entry.durationSeconds, 3000);
    expect(saved.cardioIntervals, [
      iv(1500, {env.f['level']!: 8}),
      iv(1500, {env.f['level']!: 8}),
    ]);
    expect(saved.cardioValues, {env.f['calories']!: 280.0});
  });

  testWidgets('custom field: How it counts, Per interval or Whole session '
      '(board 163, INT-6)', (tester) async {
    final env = await open(
      tester,
      fields: const [
        CardioFieldSpec.preset(CardioPreset.level),
        CardioFieldSpec.custom(name: 'Floors', unit: 'floors', step: 1),
      ],
    );
    // A new custom field counts per interval: a Log card.
    expect(find.text('Floors (floors)'), findsOneWidget);
    await tapLabel(tester, Strings.editCardio);
    await tapLabel(tester, Strings.editCustomField('Floors'));
    expect(find.text(Strings.howItCounts), findsOneWidget);
    expect(find.text(Strings.scopeNote), findsOneWidget);
    await tester.tap(find.text(Strings.wholeSession));
    await tester.pump();
    await tapText(tester, Strings.save);
    await tapText(tester, Strings.saveChanges);
    final fields = await db(tester, () => env.r.cardioFields.fields(env.x.id));
    final floors = fields.singleWhere((f) => f.name == 'Floors');
    expect(floors.scope, CardioScope.session);
    // Back on the Log: no Floors card any more.
    expect(find.text('Floors (floors)'), findsNothing);
  });
}
