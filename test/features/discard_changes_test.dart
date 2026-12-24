import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';

import '../app/swipe_convention_test.dart'
    show hardRight, location, openAt, seedCardio;
import '../helpers/pump_app.dart';

/// "Discard changes?" on Edit exercise, Edit routine, Edit weight entry and
/// Edit cardio activity (DISC-1, DISC-2, TEST_NOTES Q23 / D61).

typedef _Screen = ({
  String name,
  String title,
  String parent,
  String Function(Map<String, String> ids) edit,
  Future<void> Function(WidgetTester tester) change,
  Future<void> Function(WidgetTester tester)? revert,
});

Future<void> _rename(WidgetTester tester, String from, String to) async {
  await tester.enterText(find.widgetWithText(TextField, from), to);
  await tester.pump();
}

final _screens = <_Screen>[
  (
    name: 'Edit exercise',
    title: Strings.titleEditExercise,
    parent: Routes.exercises,
    edit: (ids) => Routes.editExercise(ids['exercise']!),
    change: (t) => _rename(t, 'Bench Press', 'Bench Press 2'),
    revert: (t) => _rename(t, 'Bench Press 2', 'Bench Press '),
  ),
  (
    name: 'Edit routine',
    title: Strings.editRoutine,
    parent: Routes.routines,
    edit: (ids) => Routes.editRoutine(ids['routine']!),
    change: (t) => _rename(t, 'Mixed', 'Mixed 2'),
    revert: (t) => _rename(t, 'Mixed 2', 'Mixed'),
  ),
  (
    name: 'Edit weight entry',
    title: Strings.titleEditEntry,
    parent: Routes.toolsWeight,
    edit: (ids) => Routes.editMeasurement(ids['measurement']!),
    change: (t) async {
      await t.tap(find.bySemanticsLabel(Strings.increaseField('Body fat')));
      await t.pump();
    },
    revert: (t) async {
      await t.tap(find.bySemanticsLabel(Strings.decreaseField('Body fat')));
      await t.pump();
    },
  ),
  (
    name: 'Edit cardio activity',
    title: Strings.titleEditCardio,
    parent: Routes.cardio,
    edit: (ids) => Routes.editCardio(ids['cardio']!),
    change: (t) async {
      await t.tap(find.text('Heart rate'));
      await t.pump();
    },
    revert: (t) async {
      await t.tap(find.text('Heart rate'));
      await t.pump();
    },
  ),
];

Future<void> _close(WidgetTester tester, String how) async {
  switch (how) {
    case 'X':
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await settle(tester);
    case 'back':
      await tester.binding.handlePopRoute();
      await settle(tester);
    case 'edge swipe':
      await hardRight(tester);
  }
}

void main() {
  for (final s in _screens) {
    group(s.name, () {
      Future<Map<String, String>> open(WidgetTester tester) async {
        final env = await openAt(tester, (_) => s.parent, seed: seedCardio);
        unawaited(env.c.read(routerProvider).push(s.edit(env.ids)));
        await settle(tester);
        expect(find.text(s.title), findsOneWidget);
        return env.ids;
      }

      for (final how in ['X', 'back', 'edge swipe']) {
        testWidgets('$how without a change closes silently', (tester) async {
          await open(tester);
          await _close(tester, how);
          expect(find.text(Strings.discardChangesTitle), findsNothing);
          expect(find.text(s.title), findsNothing);
        });

        testWidgets('$how after a change asks; Keep editing stays, '
            'Discard leaves', (tester) async {
          await open(tester);
          await s.change(tester);
          await _close(tester, how);
          expect(find.text(Strings.discardChangesTitle), findsOneWidget);
          expect(find.text(Strings.keepEditing), findsOneWidget);
          await tester.tap(find.text(Strings.keepEditing));
          await settle(tester);
          expect(find.text(Strings.discardChangesTitle), findsNothing);
          expect(find.text(s.title), findsOneWidget);

          await _close(tester, how);
          await tester.tap(find.text(Strings.discard));
          await settle(tester);
          expect(find.text(s.title), findsNothing);
        });
      }

      testWidgets('a change undone closes silently', (tester) async {
        await open(tester);
        await s.change(tester);
        await s.revert!(tester);
        await _close(tester, 'X');
        expect(find.text(Strings.discardChangesTitle), findsNothing);
        expect(find.text(s.title), findsNothing);
      });
    });
  }

  testWidgets('Discard keeps the stored values; the parent page is shown', (
    tester,
  ) async {
    final env = await openAt(tester, (_) => Routes.routines, seed: seedCardio);
    final id = env.ids['routine']!;
    unawaited(env.c.read(routerProvider).push(Routes.editRoutine(id)));
    await settle(tester);
    await _rename(tester, 'Mixed', 'Mixed 2');
    await _close(tester, 'X');
    await tester.tap(find.text(Strings.discard));
    await settle(tester);
    expect(location(env.c), Routes.routines);
    final routine = await db(tester, () => env.r.routines.byId(id));
    expect(routine!.name, 'Mixed');
  });

  testWidgets('Save changes closes without asking', (tester) async {
    final env = await openAt(tester, (_) => Routes.exercises, seed: seedCardio);
    final id = env.ids['exercise']!;
    unawaited(env.c.read(routerProvider).push(Routes.editExercise(id)));
    await settle(tester);
    await _rename(tester, 'Bench Press', 'Bench');
    await tester.tap(find.text(Strings.saveChanges));
    await settle(tester);
    expect(find.text(Strings.discardChangesTitle), findsNothing);
    expect(location(env.c), Routes.exercises);
    final exercise = await db(tester, () => env.r.exercises.byId(id));
    expect(exercise!.name, 'Bench');
  });

  testWidgets('New routine asks once a name is typed (Q40)', (tester) async {
    final env = await openAt(tester, (_) => Routes.routines);
    unawaited(env.c.read(routerProvider).push(Routes.newRoutine));
    await settle(tester);
    // Nothing typed: closes silently.
    await _close(tester, 'X');
    expect(find.text(Strings.discardChangesTitle), findsNothing);
    expect(location(env.c), Routes.routines);

    unawaited(env.c.read(routerProvider).push(Routes.newRoutine));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'Legs');
    await tester.pump();
    await _close(tester, 'X');
    expect(find.text(Strings.discardChangesTitle), findsOneWidget);
    expect(find.text(Strings.discardRoutineChangesBody), findsOneWidget);
    await tester.tap(find.text(Strings.discard));
    await settle(tester);
    expect(location(env.c), Routes.routines);
    expect(await db(tester, () => env.r.routines.watchAll().first), isEmpty);
  });
}
