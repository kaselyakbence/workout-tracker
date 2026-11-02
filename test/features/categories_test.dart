import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/app_drawer.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_theme.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/validation/names.dart';
import 'package:workoutlog/features/exercises/category_filter.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';

import '../helpers/categories.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// Sprint 3, phase T3 (N23, CAT-1 to CAT-6): the Categories page is gone;
/// the filter is on Exercises, create and rename are in New and Edit
/// exercise, hide and show are in Settings > Categories.
void main() {
  late TestRepos r;
  late Map<String, String> ids;

  /// Abs (Ab Machine), Back (Batwing Row), Legs (none) and the hidden
  /// Forearm (Wrist Curl, which then has no visible category).
  Future<void> seed(WidgetTester tester) async {
    r = TestRepos.over(openTestDb(), FakeClock(DateTime(2026, 10, 12, 17)));
    ids = await db(tester, () async {
      final abs = await r.categories.create('Abs');
      final back = await r.categories.create('Back');
      final legs = await r.categories.create('Legs');
      final forearm = await r.categories.create('Forearm');
      final machine = await r.exercises.create(
        name: 'Ab Machine',
        categoryId: abs.id,
      );
      await r.exercises.create(name: 'Batwing Row', categoryId: back.id);
      await r.exercises.create(name: 'Wrist Curl', categoryId: forearm.id);
      await r.categories.setHidden(forearm.id, hidden: true);
      return {
        'abs': abs.id,
        'back': back.id,
        'legs': legs.id,
        'forearm': forearm.id,
        'machine': machine.id,
      };
    });
  }

  group('filter on Exercises (CAT-2)', () {
    testWidgets('the sheet lists All and visible categories with counts; '
        'a tap applies and closes', (tester) async {
      await seed(tester);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      expect(find.text(Strings.categoryFilterAll), findsOneWidget);

      await openCategoryFilter(tester);
      expect(inSheet(Strings.categoryFilterTitle), findsOneWidget);
      final rows = [
        for (final label in [
          '${Strings.allExercises}, 3 exercises',
          'Abs, 1 exercise',
          'Back, 1 exercise',
          'Legs, 0 exercises', // 0 stays listed
        ])
          find.bySemanticsLabel(label),
      ];
      for (final row in rows) {
        expect(row, findsOneWidget);
      }
      // Alphabetical, All first.
      final tops = [for (final row in rows) tester.getTopLeft(row).dy];
      expect(tops, [...tops]..sort());
      expect(inSheet('Forearm'), findsNothing, reason: 'hidden');

      await tester.tap(inSheet('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomSheet), findsNothing);
      expect(find.text('Batwing Row'), findsOneWidget);
      expect(find.text('Ab Machine'), findsNothing);
      expect(
        find.bySemanticsLabel(Strings.categoryFilterLabel('Back')),
        findsOneWidget,
      );

      // The sheet marks the current choice; All brings everything back.
      await openCategoryFilter(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Back, 1 exercise')),
        isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
      );
      await tester.tap(inSheet(Strings.allExercises));
      await tester.pumpAndSettle();
      expect(find.text('Ab Machine'), findsOneWidget);
      expect(find.text('Wrist Curl'), findsOneWidget);
    });

    testWidgets('dismissing the sheet keeps the filter', (tester) async {
      await seed(tester);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      await pickCategory(tester, 'Abs');
      await openCategoryFilter(tester);
      await tester.tapAt(const Offset(195, 40)); // the scrim
      await tester.pumpAndSettle();
      expect(find.text('Batwing Row'), findsNothing);
      expect(
        find.bySemanticsLabel(Strings.categoryFilterLabel('Abs')),
        findsOneWidget,
      );
    });

    testWidgets('the filter resets to All when the screen is opened again', (
      tester,
    ) async {
      await seed(tester);
      final container = await pumpApp(
        tester,
        db: r.db,
        location: Routes.exercises,
      );
      await settle(tester);
      await pickCategory(tester, 'Back');
      expect(find.text('Ab Machine'), findsNothing);

      container.read(routerProvider).go(Routes.home);
      await settle(tester);
      container.read(routerProvider).go(Routes.exercises);
      await settle(tester);
      expect(find.text(Strings.categoryFilterAll), findsOneWidget);
      expect(find.text('Ab Machine'), findsOneWidget);
    });

    testWidgets('a category hidden while chosen falls back to All', (
      tester,
    ) async {
      await seed(tester);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      await pickCategory(tester, 'Back');
      await db(
        tester,
        () => r.categories.setHidden(ids['back']!, hidden: true),
      );
      await settle(tester);
      expect(find.text(Strings.categoryFilterAll), findsOneWidget);
      expect(find.text('Ab Machine'), findsOneWidget);
    });

    testWidgets('a chosen category fills the pill with the accent and '
        'reads its name', (tester) async {
      await seed(tester);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      final pill = find.byType(CategoryFilterPill);
      Material fill() => tester.widget<Material>(
        find.descendant(of: pill, matching: find.byType(Material)).first,
      );
      final tokens = tester.element(pill).tokens;
      expect(fill().color, isNot(tokens.primary));

      await pickCategory(tester, 'Back');
      expect(fill().color, tokens.primary);
      expect(
        find.descendant(of: pill, matching: find.text('Back')),
        findsOneWidget,
      );
      expect(find.text(Strings.categoryFilterAll), findsNothing);
    });

    testWidgets('a category whose only exercise is hidden is listed with 0', (
      tester,
    ) async {
      await seed(tester);
      await db(
        tester,
        () => r.exercises.setHidden(ids['machine']!, hidden: true),
      );
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      await openCategoryFilter(tester);
      expect(inSheet('Abs'), findsOneWidget);
      expect(
        find.bySemanticsLabel(Strings.categoryFilterRow('Abs', 0)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          Strings.categoryFilterRow(Strings.allExercises, 2),
        ),
        findsOneWidget,
      );
    });

    testWidgets('search with no match inside the category shows no '
        'results, not the empty state', (tester) async {
      await seed(tester);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      await pickCategory(tester, 'Back');
      await tester.enterText(find.byType(TextField), 'machine');
      await tester.pumpAndSettle();
      expect(find.text(Strings.exercisesNoMatch), findsOneWidget);
      expect(find.text(Strings.exercisesEmptyTitle), findsNothing);
      expect(find.text('Ab Machine'), findsNothing);
      // The search field and the pill stay, so the user can widen it.
      expect(find.byType(CategoryFilterPill), findsOneWidget);
      expect(
        find.bySemanticsLabel(Strings.categoryFilterLabel('Back')),
        findsOneWidget,
      );
    });

    testWidgets('the filter resets to All after swiping to another main '
        'page and back (NAV-11)', (tester) async {
      await seed(tester);
      final container = await pumpApp(
        tester,
        db: r.db,
        location: Routes.exercises,
      );
      await settle(tester);
      await pickCategory(tester, 'Back');
      expect(find.text('Ab Machine'), findsNothing);

      String path() => container.read(routerProvider).state.uri.path;
      // Soft swipes in the body (only the bodies slide, NAV-21).
      await tester.dragFrom(const Offset(330, 500), const Offset(-260, 0));
      await settle(tester);
      expect(path(), isNot(Routes.exercises));
      await tester.dragFrom(const Offset(60, 500), const Offset(260, 0));
      await settle(tester);
      expect(path(), Routes.exercises);
      expect(find.text(Strings.categoryFilterAll), findsOneWidget);
      expect(find.text('Ab Machine'), findsOneWidget);
    });
  });

  group('New and Edit exercise (CAT-3, CAT-4)', () {
    testWidgets('+ New creates a category and selects it', (tester) async {
      useTallView(tester);
      await seed(tester);
      await pumpApp(
        tester,
        db: r.db,
        location: Routes.editExercise(ids['machine']!),
      );
      await settle(tester);
      await tester.tap(find.text(Strings.newChip));
      await tester.pumpAndSettle();
      expect(find.text(Strings.categoryNamePlaceholder), findsOneWidget);

      // EX-10: unique case-insensitively, including hidden ones.
      await tester.enterText(find.byType(TextField).last, 'forearm');
      await tester.tap(find.text(Strings.save).last);
      await settle(tester);
      expect(
        find.text(Strings.duplicateName(hidden: true)),
        findsOneWidget,
        reason: 'clashes with the hidden Forearm',
      );

      await tester.enterText(find.byType(TextField).last, 'Shoulders');
      await tester.tap(find.text(Strings.save).last);
      await settle(tester);
      expect(find.byType(Dialog), findsNothing);
      expect(
        tester.getSemantics(
          find
              .ancestor(
                of: find.text('Shoulders'),
                matching: find.byType(Semantics),
              )
              .first,
        ),
        isSemantics(isSelected: true),
      );
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      final saved = (await db(
        tester,
        () => r.exercises.byId(ids['machine']!),
      ))!;
      final shoulders = (await db(
        tester,
        () => r.categories.byId(saved.categoryId!),
      ))!;
      expect(shoulders.name, 'Shoulders');
    });

    testWidgets('+ New in New exercise creates a category, selects it and '
        'the exercise is saved with it', (tester) async {
      useTallView(tester);
      await seed(tester);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      await tester.tap(find.byTooltip(Strings.newExercise));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Lateral Raise');
      await tester.tap(find.text(Strings.newChip));
      await tester.pumpAndSettle();
      expect(find.text(Strings.categoryNamePlaceholder), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Shoulders');
      await tester.tap(find.text(Strings.save).last);
      await settle(tester);
      expect(find.byType(Dialog), findsNothing);
      expect(
        tester.getSemantics(
          find
              .ancestor(
                of: find.text('Shoulders'),
                matching: find.byType(Semantics),
              )
              .first,
        ),
        isSemantics(isSelected: true),
      );

      await tester.tap(find.text(Strings.save));
      await settle(tester);
      expect(find.byType(AppBottomSheet), findsNothing);
      final created = (await db(
        tester,
        () => r.exercises.watchSummaries().first,
      )).singleWhere((s) => s.exercise.name == 'Lateral Raise');
      final category = (await db(
        tester,
        () => r.categories.byId(created.exercise.categoryId!),
      ))!;
      expect(category.name, 'Shoulders');
    });

    testWidgets('Rename mode: dashed chips, no + New, a hint; Done leaves', (
      tester,
    ) async {
      await seed(tester);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      await tester.tap(find.byTooltip(Strings.newExercise));
      await tester.pumpAndSettle();
      expect(find.text(Strings.none), findsOneWidget);
      expect(find.text(Strings.newChip), findsOneWidget);

      await tester.tap(find.text(Strings.rename));
      await tester.pumpAndSettle();
      expect(find.text(Strings.done), findsOneWidget);
      expect(find.text(Strings.newChip), findsNothing);
      expect(find.text(Strings.categoryRenameHint), findsOneWidget);
      expect(find.text(Strings.none), findsOneWidget, reason: 'stays plain');
      for (final name in ['Abs', 'Back', 'Legs']) {
        expect(
          find.bySemanticsLabel(Strings.renameCategoryLabel(name)),
          findsOneWidget,
        );
      }
      expect(
        find.bySemanticsLabel(Strings.renameCategoryLabel('Forearm')),
        findsNothing,
      );

      await tester.tap(find.text(Strings.done));
      await tester.pumpAndSettle();
      expect(find.text(Strings.rename), findsOneWidget);
      expect(find.text(Strings.newChip), findsOneWidget);
    });

    testWidgets('renaming applies everywhere and checks uniqueness', (
      tester,
    ) async {
      useTallView(tester);
      await seed(tester);
      final container = await pumpApp(
        tester,
        db: r.db,
        location: Routes.editExercise(ids['machine']!),
      );
      await settle(tester);
      await tester.tap(find.text(Strings.rename));
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsLabel(Strings.renameCategoryLabel('Abs')),
      );
      await tester.pumpAndSettle();
      expect(find.text(Strings.renameCategory), findsOneWidget);
      expect(find.text(Strings.categoryUsage(1)), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, ' BACK ');
      await tester.tap(find.text(Strings.save).last);
      await settle(tester);
      expect(find.text(Strings.duplicateName(hidden: false)), findsOneWidget);

      // The routine picker's built-in chip (FIX-30d).
      await tester.enterText(find.byType(TextField).last, 'cardio');
      await tester.tap(find.text(Strings.save).last);
      await settle(tester);
      expect(
        find.text(
          Strings.nameError(NameError.reserved, NameRules.categoryMaxLength),
        ),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).last, 'Core');
      await tester.tap(find.text(Strings.save).last);
      await settle(tester);
      expect(find.byType(Dialog), findsNothing);
      expect(
        find.bySemanticsLabel(Strings.renameCategoryLabel('Core')),
        findsOneWidget,
        reason: 'still in rename mode, under the new name',
      );
      expect(
        (await db(tester, () => r.categories.byId(ids['abs']!)))!.name,
        'Core',
      );

      // The exercise keeps its link; the list shows the new name.
      container.read(routerProvider).go(Routes.exercises);
      await settle(tester);
      expect(find.text('Core'), findsOneWidget);
      await openCategoryFilter(tester);
      expect(inSheet('Core'), findsOneWidget);
      expect(inSheet('Abs'), findsNothing);
    });

    testWidgets('no categories: no Rename button', (tester) async {
      await pumpApp(tester, location: Routes.exercises);
      await settle(tester);
      await tester.tap(find.text(Strings.addExercise).last);
      await tester.pumpAndSettle();
      expect(find.text(Strings.fieldCategoryOptional), findsOneWidget);
      expect(find.text(Strings.rename), findsNothing);
      expect(find.text(Strings.newChip), findsOneWidget);
    });
  });

  group('default category on New exercise (FIX-25, 58)', () {
    /// Checks whether the New exercise sheet's chip [label] is selected.
    void expectSelected(WidgetTester tester, String label, bool on) => expect(
      tester.getSemantics(
        find
            .ancestor(of: inSheet(label), matching: find.byType(Semantics))
            .first,
      ),
      isSemantics(isSelected: on),
      reason: label,
    );

    Future<void> openNewExercise(WidgetTester tester) async {
      await tester.tap(find.byTooltip(Strings.newExercise));
      await tester.pumpAndSettle();
      expect(inSheet(Strings.newExercise), findsOneWidget);
    }

    testWidgets('the filter category is preselected and saved', (tester) async {
      useTallView(tester);
      await seed(tester);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      await pickCategory(tester, 'Abs');
      await openNewExercise(tester);
      expectSelected(tester, 'Abs', true);
      expectSelected(tester, Strings.none, false);

      await tester.enterText(find.byType(TextField).last, 'Crunch');
      await tester.tap(find.text(Strings.save));
      await settle(tester);
      expect(find.byType(AppBottomSheet), findsNothing);
      final created = (await db(
        tester,
        () => r.exercises.watchSummaries().first,
      )).singleWhere((s) => s.exercise.name == 'Crunch');
      expect(created.exercise.categoryId, ids['abs']);
    });

    testWidgets('from All it stays None', (tester) async {
      useTallView(tester);
      await seed(tester);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      await pickCategory(tester, 'Back');
      await pickCategory(tester, Strings.allExercises);
      await openNewExercise(tester);
      expectSelected(tester, Strings.none, true);
      for (final name in ['Abs', 'Back', 'Legs']) {
        expectSelected(tester, name, false);
      }
    });

    testWidgets('a category hidden meanwhile falls back to None', (
      tester,
    ) async {
      useTallView(tester);
      await seed(tester);
      await pumpApp(tester, db: r.db, location: Routes.exercises);
      await settle(tester);
      await pickCategory(tester, 'Back');
      await db(
        tester,
        () => r.categories.setHidden(ids['back']!, hidden: true),
      );
      await settle(tester);
      await openNewExercise(tester);
      expect(inSheet('Back'), findsNothing);
      expectSelected(tester, Strings.none, true);
    });
  });

  group('Settings > Categories (CAT-5)', () {
    testWidgets('the switch hides and shows; hidden leaves the filter and '
        'the chips; exercises keep the link', (tester) async {
      useTallView(tester);
      await seed(tester);
      final container = await pumpApp(
        tester,
        db: r.db,
        location: Routes.settings,
      );
      await settle(tester);
      await reveal(tester, find.text(Strings.titleCategories));
      await tester.tap(find.text(Strings.titleCategories));
      await settle(tester);
      expect(find.text(Strings.categoriesIntro), findsOneWidget);
      // Every category, hidden included, alphabetical.
      final names = ['Abs', 'Back', 'Forearm', 'Legs'];
      final tops = [for (final n in names) tester.getTopLeft(find.text(n)).dy];
      expect(tops, [...tops]..sort());
      expect(find.text(Strings.categoryMeta(1, hidden: true)), findsOneWidget);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(Strings.showCategory('Forearm')),
        ),
        isSemantics(isToggled: false, hasToggledState: true),
      );

      await tester.tap(find.bySemanticsLabel(Strings.showCategory('Abs')));
      await settle(tester);
      expect(
        (await db(tester, () => r.categories.byId(ids['abs']!)))!.hidden,
        isTrue,
      );
      expect(
        find.text(Strings.categoryMeta(1, hidden: true)),
        findsNWidgets(2),
      );

      container.read(routerProvider).go(Routes.exercises);
      await settle(tester);
      expect(find.text('Ab Machine'), findsOneWidget);
      expect(find.text('Abs'), findsNothing, reason: 'no category label');
      await openCategoryFilter(tester);
      expect(inSheet('Abs'), findsNothing);
      await tester.tapAt(const Offset(195, 40));
      await tester.pumpAndSettle();

      container.read(routerProvider).go(Routes.editExercise(ids['machine']!));
      await settle(tester);
      expect(find.text('Abs'), findsNothing, reason: 'not in the chips');
      // Saving with the category hidden keeps the link (EX-11).
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      expect(
        (await db(tester, () => r.exercises.byId(ids['machine']!)))!.categoryId,
        ids['abs'],
      );

      container.read(routerProvider).go(Routes.settingsCategories);
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.showCategory('Abs')));
      await settle(tester);
      container.read(routerProvider).go(Routes.exercises);
      await settle(tester);
      expect(find.text('Abs'), findsOneWidget, reason: 're-linked');
    });

    testWidgets('with no categories it says where to create them', (
      tester,
    ) async {
      await pumpApp(tester, location: Routes.settingsCategories);
      await settle(tester);
      expect(find.text(Strings.categoriesNone), findsOneWidget);
    });
  });

  group('the Categories page is gone (CAT-1)', () {
    testWidgets('no drawer item; Hidden items lists exercises only', (
      tester,
    ) async {
      await seed(tester);
      await db(
        tester,
        () => r.exercises.setHidden(ids['machine']!, hidden: true),
      );
      await pumpApp(tester, db: r.db, location: Routes.settingsHidden);
      await settle(tester);
      expect(find.text(Strings.hiddenIntro), findsOneWidget);
      expect(find.text('Ab Machine'), findsOneWidget);
      expect(find.text('Forearm'), findsNothing);
      expect(find.text('CATEGORIES'), findsNothing);

      await tester.tap(find.bySemanticsLabel(Strings.backToSettings));
      await settle(tester);
      // Settings is a sub-screen (NAV-26): back to the pages first.
      await tester.tap(find.bySemanticsLabel(Strings.a11yBack));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
      await tester.pumpAndSettle();
      final drawer = find.byType(AppDrawer);
      expect(
        find.descendant(of: drawer, matching: find.text('Categories')),
        findsNothing,
      );
      expect(AppDrawer.sectionFor('/categories'), Routes.home);
    });
  });
}
