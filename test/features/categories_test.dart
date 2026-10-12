import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/data/providers.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('empty state (17) creates the first category', (tester) async {
    final container = await pumpApp(tester, location: Routes.categories);
    expect(find.text(Strings.categoriesEmptyTitle), findsOneWidget);

    await tester.tap(find.text(Strings.newCategory));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  Legs ');
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();

    expect(find.text(Strings.categoriesEmptyTitle), findsNothing);
    expect(find.text('Legs'), findsOneWidget);
    expect(find.text('0 exercises'), findsOneWidget);
    final saved = await db(
      tester,
      () => container.read(categoryRepositoryProvider).watchVisible().first,
    );
    expect(saved.single.name, 'Legs');
  });

  testWidgets('duplicate names show an inline error (EX-10)', (tester) async {
    final container = await pumpApp(tester, location: Routes.categories);
    final repo = container.read(categoryRepositoryProvider);
    await db(tester, () async {
      final abs = await repo.create('Abs');
      await repo.setHidden(abs.id, hidden: true);
      await repo.create('Back');
    });
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.newCategory));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'back');
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    expect(find.text(Strings.duplicateName(hidden: false)), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'ABS');
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    expect(find.text(Strings.duplicateName(hidden: true)), findsOneWidget);
  });

  testWidgets('edit sheet renames; hide and restore round trip (EX-11)', (
    tester,
  ) async {
    final container = await pumpApp(tester, location: Routes.categories);
    await db(tester, () async {
      final chest = await container
          .read(categoryRepositoryProvider)
          .create('Chest');
      await container
          .read(exerciseRepositoryProvider)
          .create(name: 'Bench', categoryId: chest.id);
    });
    await tester.pumpAndSettle();
    expect(find.text('1 exercise'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(Strings.editCategoryLabel('Chest')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.categoryUsage(1)), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Pecs');
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    expect(find.text('Pecs'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(Strings.editCategoryLabel('Pecs')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.hideCategory));
    await tester.pumpAndSettle();
    expect(find.text('Pecs'), findsNothing);
    expect(find.text(Strings.categoriesEmptyTitle), findsOneWidget);

    final router = container.read(routerProvider);
    router.go(Routes.settingsHidden);
    await tester.pumpAndSettle();
    expect(find.text('Pecs'), findsOneWidget);
    expect(find.text('1 exercise'), findsOneWidget);
    await tester.tap(find.text(Strings.restore));
    await tester.pumpAndSettle();
    // The row stays, marked restored (pill and meta).
    expect(find.text(Strings.restored), findsNWidgets(2));

    router.go(Routes.categories);
    await tester.pumpAndSettle();
    expect(find.text('Pecs'), findsOneWidget);
    expect(find.text('1 exercise'), findsOneWidget);
  });
}
