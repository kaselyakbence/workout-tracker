import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/shared/widgets/icon_square_button.dart';
import 'package:workoutlog/shared/widgets/set_row.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'log_test.dart' show openLog;

/// Editing a set before Finish exercise (FIX-33, wireframe 57, TEST_NOTES
/// 33).

final _yesterday = ZonedInstant.fromDateTime(DateTime(2026, 10, 11, 17));

/// Bench Press with a draft of 8, 8 and 6 reps × 88 lb, done yesterday.
Future<Exercise> _benchDraft(TestRepos r) async {
  final x = await r.exercises.create(name: 'Bench Press');
  for (final reps in [8, 8, 6]) {
    await r.entries.addDraftSet(
      exerciseId: x.id,
      set: SetData(
        reps: reps,
        weightKg: UnitConverter.displayToKg(88, WeightUnit.lb),
      ),
      performedAt: _yesterday,
    );
  }
  return x;
}

Finder _button(String label) => find.byWidgetPredicate(
  (w) => w is IconSquareButton && w.semanticLabel == label,
);

Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.tap(_button(label));
  await settle(tester);
}

/// The number of the highlighted row, or `null`.
int? _editedRow(WidgetTester tester) => tester
    .widgetList<SetRow>(find.byType(SetRow))
    .where((r) => r.editing)
    .map((r) => r.number)
    .firstOrNull;

Future<List<SetData>> _draftSets(WidgetTester tester, TestRepos r) async {
  final x = (await db(
    tester,
    () => r.exercises.watchSummaries().first,
  )).single.exercise;
  return (await db(tester, () => r.entries.draftFor(x.id)))!.setData;
}

void main() {
  testWidgets('every set has a pencil beside its X (FIX-33a)', (tester) async {
    await openLog(tester, setUp: _benchDraft);
    for (final n in [1, 2, 3]) {
      expect(find.bySemanticsLabel(Strings.editSet(n)), findsOneWidget);
      expect(find.bySemanticsLabel(Strings.deleteSet(n)), findsOneWidget);
      final pencil = tester.getRect(_button(Strings.editSet(n)));
      final x = tester.getRect(_button(Strings.deleteSet(n)));
      expect(pencil.size, const Size(44, 44));
      expect(pencil.right, x.left, reason: 'the pencil sits left of the X');
    }
    expect(_editedRow(tester), isNull);
  });

  testWidgets('rows are 44 dp with the hairline inside; the edited row adds '
      'its 1.5 dp outline (57)', (tester) async {
    await openLog(tester, setUp: _benchDraft);
    double height(int n) =>
        tester.getSize(find.byType(SetRow).at(n - 1)).height;
    expect([height(1), height(2), height(3)], [44, 44, 44]);
    await _tapButton(tester, Strings.editSet(2));
    // The markup's border-box row: the 44 dp buttons plus 2 x 1.5 dp.
    expect([height(1), height(2), height(3)], [44, 47, 44]);
  });

  testWidgets('the pencil loads the set: Save set N, Cancel instead of the '
      'date button, the row highlighted (FIX-33b, FIX-33c)', (tester) async {
    await openLog(tester, setUp: _benchDraft);
    // The draft's last set is pre-filled (6); edit set 1 (8).
    await _tapButton(tester, Strings.editSet(1));
    expect(find.text('8'), findsOneWidget);
    expect(find.text('88'), findsOneWidget);
    expect(find.text(Strings.saveSet(1)), findsOneWidget);
    expect(find.text(Strings.addSet), findsNothing);
    expect(find.bySemanticsLabel(Strings.cancelEditingSet), findsOneWidget);
    expect(find.bySemanticsLabel(Strings.changeDateTime), findsNothing);
    expect(_editedRow(tester), 1);
    expect(
      tester.getSize(find.bySemanticsLabel(Strings.cancelEditingSet)).width,
      104,
    );

    // Another pencil switches to that set.
    await _tapButton(tester, Strings.editSet(3));
    expect(find.text('6'), findsOneWidget);
    expect(find.text(Strings.saveSet(3)), findsOneWidget);
    expect(_editedRow(tester), 3);
  });

  testWidgets('Save set N replaces the set and keeps the date and time '
      '(FIX-33d)', (tester) async {
    final env = await openLog(tester, setUp: _benchDraft);
    final before = (await db(
      tester,
      () => env.r.entries.watchDrafts().first,
    )).single.entry;
    await _tapButton(tester, Strings.editSet(2));
    await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
    await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
    await tester.pump();
    expect(find.text('10'), findsOneWidget);
    await tester.tap(find.text(Strings.saveSet(2)));
    await settle(tester);

    final sets = await _draftSets(tester, env.r);
    expect([for (final s in sets) s.reps], [8, 10, 6]);
    final after = (await db(
      tester,
      () => env.r.entries.watchDrafts().first,
    )).single.entry;
    expect(after.performedAt, before.performedAt);
    expect(find.text('10 reps × 88 lb'), findsOneWidget);
    expect(find.text('THIS SESSION · 11/10 17:00'), findsOneWidget);

    // Back to adding: the next set is pre-filled again (the draft's last).
    expect(find.text(Strings.addSet), findsOneWidget);
    expect(find.bySemanticsLabel(Strings.changeDateTime), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(_editedRow(tester), isNull);
    // Not a new set: the rest timer stays idle.
    expect(find.bySemanticsLabel(Strings.pauseRestTimer), findsNothing);
  });

  testWidgets('Save set N needs at least 1 rep', (tester) async {
    final env = await openLog(tester, setUp: _benchDraft);
    await _tapButton(tester, Strings.editSet(3));
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.decreaseReps));
    }
    await tester.tap(find.text(Strings.saveSet(3)));
    await settle(tester);
    expect(find.text(Strings.needOneRep), findsOneWidget);
    expect(find.text(Strings.saveSet(3)), findsOneWidget, reason: 'editing');
    final sets = await _draftSets(tester, env.r);
    expect([for (final s in sets) s.reps], [8, 8, 6]);
  });

  testWidgets('Cancel drops the edit and saves nothing', (tester) async {
    final env = await openLog(tester, setUp: _benchDraft);
    await _tapButton(tester, Strings.editSet(1));
    await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(Strings.cancelEditingSet));
    await settle(tester);
    expect(find.text(Strings.addSet), findsOneWidget);
    expect(find.text('6'), findsOneWidget, reason: 'the next set again');
    expect(_editedRow(tester), isNull);
    final sets = await _draftSets(tester, env.r);
    expect([for (final s in sets) s.reps], [8, 8, 6]);
  });

  testWidgets('deleting another set keeps the edit, renumbered; deleting '
      'the edited set ends it', (tester) async {
    final env = await openLog(tester, setUp: _benchDraft);
    await _tapButton(tester, Strings.editSet(3));
    await _tapButton(tester, Strings.deleteSet(1));
    expect(find.text(Strings.saveSet(2)), findsOneWidget);
    expect(_editedRow(tester), 2);
    await _tapButton(tester, Strings.deleteSet(2));
    expect(find.text(Strings.addSet), findsOneWidget);
    expect(_editedRow(tester), isNull);
    final sets = await _draftSets(tester, env.r);
    expect([for (final s in sets) s.reps], [8]);
  });

  testWidgets('leaving the screen mid-edit drops the edit, without a dialog '
      '(FIX-33e)', (tester) async {
    final env = await openLog(tester, setUp: _benchDraft);
    final id = (await db(
      tester,
      () => env.r.exercises.watchSummaries().first,
    )).single.exercise.id;
    await _tapButton(tester, Strings.editSet(1));
    await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
    await tester.pump();
    final router = env.container.read(routerProvider);
    router.go(Routes.exercises);
    await settle(tester);
    expect(find.text(Strings.discardChangesTitle), findsNothing);
    unawaited(router.push(Routes.exercise(id)));
    await settle(tester);
    expect(find.text(Strings.addSet), findsOneWidget);
    expect(_editedRow(tester), isNull);
    final sets = await _draftSets(tester, env.r);
    expect([for (final s in sets) s.reps], [8, 8, 6]);
  });
}
