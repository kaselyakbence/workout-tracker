import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/providers.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/settings/theme_preference.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('shows the defaults (section 13)', (tester) async {
    await pumpApp(tester, location: Routes.settings);
    expect(find.text(Strings.settingsThemeHintDefault), findsOneWidget);
    expect(find.text('01:45'), findsOneWidget);
    expect(find.text('3 days'), findsOneWidget);
    expect(
      tester.getSemantics(find.text(Strings.unitKilograms)),
      isSemantics(isSelected: true),
    );
  });

  testWidgets('every control persists and applies immediately', (tester) async {
    useTallView(tester);
    final container = await pumpApp(tester, location: Routes.settings);
    final repo = container.read(settingsRepositoryProvider);
    Future<AppSettings> saved() => db(tester, repo.load);
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await settle(tester);
    }

    await tap(find.text(Strings.unitPounds));
    expect((await saved()).weightUnit, WeightUnit.lb);

    await tap(find.bySemanticsLabel(Strings.settingsRestIncrease));
    expect(find.text('02:00'), findsOneWidget);
    expect((await saved()).restSeconds, 120);

    await tap(find.bySemanticsLabel(Strings.settingsFewerDays));
    expect(find.text('2 days'), findsOneWidget);
    expect((await saved()).draftRetentionDays, 2);

    await tap(find.text(Strings.weekSun));
    expect((await saved()).weekStart, WeekStart.sun);

    await tap(find.text(Strings.themeSystem));
    expect((await saved()).theme, ThemePreference.system);
    expect(find.text(Strings.settingsThemeHintSystem), findsOneWidget);
  });

  testWidgets('steppers stop at their limits (SET-3, SET-4)', (tester) async {
    final container = await pumpApp(tester, location: Routes.settings);
    final repo = container.read(settingsRepositoryProvider);
    await db(tester, () async {
      await repo.setRestSeconds(RestTimerLimits.minSeconds);
      await repo.setDraftRetentionDays(14);
    });
    await tester.pumpAndSettle();

    expect(find.text('00:15'), findsOneWidget);
    expect(find.text('14 days'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel(Strings.settingsRestDecrease)),
      isSemantics(isEnabled: false),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(Strings.settingsMoreDays)),
      isSemantics(isEnabled: false),
    );

    await db(tester, () => repo.setDraftRetentionDays(1));
    await tester.pumpAndSettle();
    expect(find.text('1 day'), findsOneWidget);
  });

  testWidgets('Hidden items row opens the screen', (tester) async {
    useTallView(tester);
    await pumpApp(tester, location: Routes.settings);
    await tester.tap(find.text(Strings.titleHiddenItems));
    await settle(tester);
    expect(find.text(Strings.hiddenIntro), findsOneWidget);
  });

  testWidgets('no overflow at 360 dp and 1.3x text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpApp(tester, location: Routes.settings);
    // Sprint 2's taller Units card puts Training below the fold here.
    await tester.scrollUntilVisible(
      find.text('01:45'),
      200,
      scrollable: pageList(),
    );
    expect(find.text('01:45'), findsOneWidget); // on one line, not wrapped
    expect(tester.takeException(), isNull);
  });
}
