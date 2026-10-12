import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/app_drawer.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/data/providers.dart';
import 'package:workoutlog/domain/settings/theme_preference.dart';

import '../helpers/pump_app.dart';

/// The app-bar title is the only header-semantics Text inside the top bar;
/// matching on the exact string is enough for placeholder screens.
Finder titleText(String title) => find.text(title);

Future<void> openDrawer(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
  await tester.pumpAndSettle();
  expect(find.byType(AppDrawer), findsOneWidget);
}

Finder inDrawer(String label) =>
    find.descendant(of: find.byType(AppDrawer), matching: find.text(label));

void main() {
  testWidgets('starts on Home in dark theme', (tester) async {
    await pumpApp(tester);
    expect(titleText(Strings.navHome), findsOneWidget);
    final context = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  testWidgets('drawer navigates between top-level screens', (tester) async {
    await pumpApp(tester);

    for (final label in [
      Strings.navExercises,
      Strings.navCategories,
      Strings.navTools,
      Strings.navSettings,
      Strings.navHome,
    ]) {
      await openDrawer(tester);
      await tester.tap(inDrawer(label));
      await tester.pumpAndSettle();
      expect(find.byType(AppDrawer), findsNothing, reason: 'drawer closes');
      expect(titleText(label), findsOneWidget);
    }
  });

  testWidgets('drawer highlights the active item and Routines is disabled', (
    tester,
  ) async {
    await pumpApp(tester);
    await openDrawer(tester);

    expect(inDrawer(Strings.navSoon), findsOneWidget);
    await tester.tap(inDrawer(Strings.navRoutines));
    await tester.pumpAndSettle();
    // Still open: the disabled item does nothing.
    expect(find.byType(AppDrawer), findsOneWidget);

    expect(
      tester.getSemantics(inDrawer(Strings.navHome)),
      isSemantics(isSelected: true, isButton: true),
    );
    expect(
      tester.getSemantics(inDrawer(Strings.navRoutines)),
      isSemantics(isEnabled: false),
    );
  });

  testWidgets('scrim tap closes the drawer', (tester) async {
    await pumpApp(tester);
    await openDrawer(tester);
    await tester.tapAt(const Offset(AppSize.drawerWidth + 40, 400));
    await tester.pumpAndSettle();
    expect(find.byType(AppDrawer), findsNothing);
  });

  testWidgets('pushed detail screen shows back and returns', (tester) async {
    final container = await pumpApp(tester);
    container.read(routerProvider).go(Routes.exercises);
    await tester.pumpAndSettle();
    unawaited(container.read(routerProvider).push(Routes.exercise('abc')));
    await tester.pumpAndSettle();

    expect(titleText(Strings.titleExercise), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(Strings.backToExercises));
    await tester.pumpAndSettle();
    expect(titleText(Strings.navExercises), findsOneWidget);
  });

  testWidgets('theme control switches the whole app to light', (tester) async {
    final container = await pumpApp(tester);
    await openDrawer(tester);
    await tester.tap(inDrawer(Strings.navSettings));
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.themeLight));
    await tester.pumpAndSettle();

    expect(
      (await container.read(settingsRepositoryProvider).load()).theme,
      ThemePreference.light,
    );
    final context = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(context).brightness, Brightness.light);
    expect(Theme.of(context).scaffoldBackgroundColor, AppTokens.light.bg);
  });

  testWidgets('drawer and settings survive 1.3x font scale', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    // A small phone (360 x 640 logical).
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await pumpApp(tester);
    await openDrawer(tester);
    await tester.tap(inDrawer(Strings.navSettings));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  group('every route resolves', () {
    final cases = {
      Routes.home: Strings.navHome,
      Routes.exercises: Strings.navExercises,
      Routes.exercise('x'): Strings.titleExercise,
      Routes.editExercise('x'): Strings.titleEditExercise,
      Routes.categories: Strings.navCategories,
      Routes.tools: Strings.navTools,
      Routes.toolsHistory: Strings.titleHistory,
      Routes.toolsCalendar: Strings.titleCalendar,
      Routes.toolsWeight: Strings.titleWeight,
      Routes.settings: Strings.navSettings,
      Routes.settingsHidden: Strings.titleHiddenItems,
      Routes.editEntry('x'): Strings.titleEditSession,
    };
    for (final MapEntry(key: path, value: title) in cases.entries) {
      testWidgets(path, (tester) async {
        final container = await pumpApp(tester);
        container.read(routerProvider).go(path);
        await tester.pumpAndSettle();
        expect(titleText(title), findsOneWidget);
        expect(
          container.read(routerProvider).state.uri.path,
          path,
          reason: 'no redirect',
        );
      });
    }
  });

  test('sectionFor maps nested paths to their drawer item', () {
    expect(AppDrawer.sectionFor('/'), Routes.home);
    expect(AppDrawer.sectionFor('/exercises/abc/edit'), Routes.exercises);
    expect(AppDrawer.sectionFor('/tools/calendar'), Routes.tools);
    expect(AppDrawer.sectionFor('/settings/hidden'), Routes.settings);
    expect(AppDrawer.sectionFor('/entries/x/edit'), Routes.home);
  });
}
