import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/repositories/drift_install_state_repository.dart';
import 'package:workoutlog/domain/first_run.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/settings/appearance.dart';

import '../helpers/fake_app_icon_switcher.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// The first-run profile (SAMPLE_DATA appendix, section 2): a fresh
/// install as `bootstrap` leaves it (`firstRunDone = false`, kg, km,
/// Monday), opened on [location] (Welcome by default).
Future<TestRepos> openFlow(
  WidgetTester tester, {
  String location = Routes.firstRun,
  Future<void> Function(TestRepos r)? seed,
  bool replayTutorial = false,
  FakeAppIconSwitcher? icons,
}) async {
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  await tester.runAsync(() async {
    await r.install.prepare(
      freshDatabase: true,
      nowMillis: 0,
      region: RegionDefaults.of(null),
    );
    await seed?.call(r);
  });
  await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    location: location,
    replayTutorial: replayTutorial,
    icons: icons,
  );
  await settle(tester);
  return r;
}

Future<Map<String, String>> keys(WidgetTester tester, TestRepos r) => db(
  tester,
  () async => {
    for (final row in await r.db.select(r.db.settings).get())
      row.key: row.value,
  },
);

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await settle(tester);
}

Future<void> back(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel(Strings.a11yBack));
  await settle(tester);
}

void main() {
  testWidgets('Welcome (59): copy, step 1 of 4, no back button; Skip ends '
      'the flow on Home (RUN-2, RUN-6, RUN-7)', (tester) async {
    final r = await openFlow(tester);
    expect(find.text(Strings.appName), findsOneWidget);
    expect(find.text(Strings.welcomeLead), findsOneWidget);
    for (final fact in Strings.welcomeFacts) {
      expect(find.text(fact), findsOneWidget);
    }
    expect(find.bySemanticsLabel(Strings.a11yStepOf(1, 4)), findsOneWidget);
    expect(find.bySemanticsLabel(Strings.a11yBack), findsNothing);
    expect(find.text(Strings.getStarted), findsOneWidget);

    await tapText(tester, Strings.skip);
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    expect((await keys(tester, r))['firstRunDone'], 'true');
    // Defaults kept: nothing was chosen.
    final s = await db(tester, r.settings.load);
    expect(
      (s.weightUnit, s.distanceUnit, s.weekStart),
      (WeightUnit.kg, DistanceUnit.km, WeekStart.mon),
    );
  });

  AppTokens tokensOn(WidgetTester tester, String text) =>
      Theme.of(tester.element(find.text(text))).extension<AppTokens>()!;

  testWidgets('Get started, Pick your look (87): step 2 of 4, Cobalt and '
      'System selected; a tap recolours the screen at once and writes the '
      'setting (RUN-9 to RUN-11)', (tester) async {
    useTallView(tester);
    final r = await openFlow(tester);
    expect(tokensOn(tester, Strings.getStarted), AppTokens.cobaltDark);
    await tapText(tester, Strings.getStarted);
    expect(find.text(Strings.lookTitle), findsOneWidget);
    expect(find.text(Strings.lookIntro), findsOneWidget);
    expect(find.bySemanticsLabel(Strings.a11yStepOf(2, 4)), findsOneWidget);
    expect(find.text(Strings.modeHint), findsOneWidget);
    for (final id in ThemeId.values) {
      expect(find.text(Strings.themeTagline(id)), findsOneWidget);
    }
    expect(
      tester.getSemantics(
        find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.cobalt)),
      ),
      isSemantics(isChecked: true),
    );
    expect(
      tester.getSemantics(find.text(Strings.modeSystem)),
      isSemantics(isSelected: true, isButton: true),
    );

    await tapText(tester, Strings.themeName(ThemeId.blush));
    expect(tokensOn(tester, Strings.lookTitle), AppTokens.blushDark);
    expect(
      tester.getSemantics(
        find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.blush)),
      ),
      isSemantics(isChecked: true),
    );
    await tapText(tester, Strings.modeLight);
    expect(tokensOn(tester, Strings.lookTitle), AppTokens.blushLight);
    final s = await db(tester, r.settings.load);
    expect((s.themeId, s.mode), (ThemeId.blush, ModeSetting.light));

    // Continue goes to Units; Back comes back with the choice kept.
    await tapText(tester, Strings.continueLabel);
    expect(find.text(Strings.unitsTitle), findsOneWidget);
    expect(tokensOn(tester, Strings.unitsTitle), AppTokens.blushLight);
    await back(tester);
    expect(
      tester.getSemantics(find.text(Strings.modeLight)),
      isSemantics(isSelected: true, isButton: true),
    );
  });

  testWidgets('the icon switches once, at the end of the flow, to the '
      'theme picked; never during the taps, with no notice (RUN-12)', (
    tester,
  ) async {
    final icons = FakeAppIconSwitcher(ThemeId.cobalt);
    await openFlow(tester, icons: icons);
    await tapText(tester, Strings.getStarted);
    await tapText(tester, Strings.themeName(ThemeId.blush));
    await tapText(tester, Strings.themeName(ThemeId.forest));
    await tapText(tester, Strings.modeLight);
    await tapText(tester, Strings.continueLabel);
    expect(icons.selected, isEmpty);
    await tapText(tester, Strings.skip);
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    expect(find.text(Strings.iconNoticeBody), findsNothing);
    expect(icons.selected, [ThemeId.forest]);
  });

  testWidgets('Skip on Welcome keeps the Cobalt icon (RUN-12)', (tester) async {
    final icons = FakeAppIconSwitcher(ThemeId.cobalt);
    await openFlow(tester, icons: icons);
    await tapText(tester, Strings.skip);
    expect(icons.selected, isEmpty);
  });

  testWidgets('Skip keeps Cobalt and System (RUN-11); Skip on Pick your '
      'look keeps what is selected, like Units (RUN-3)', (tester) async {
    final r = await openFlow(tester);
    await tapText(tester, Strings.skip);
    final s = await db(tester, r.settings.load);
    expect((s.themeId, s.mode), (ThemeId.cobalt, ModeSetting.system));
    expect((await keys(tester, r)).containsKey('themeId'), isFalse);
  });

  testWidgets('Pick your look: Skip keeps the tapped theme and ends the '
      'flow', (tester) async {
    final r = await openFlow(tester);
    await tapText(tester, Strings.getStarted);
    await tapText(tester, Strings.themeName(ThemeId.forest));
    await tapText(tester, Strings.skip);
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    expect((await keys(tester, r))['firstRunDone'], 'true');
    final s = await db(tester, r.settings.load);
    expect((s.themeId, s.mode), (ThemeId.forest, ModeSetting.system));
    expect(tokensOn(tester, Strings.homeEmptyTitle), AppTokens.forestDark);
  });

  testWidgets('Get started, Units (60): choices write the settings Settings '
      'shows; Continue, Start (61), Start empty ends on Home (RUN-3, '
      'RUN-5)', (tester) async {
    final r = await openFlow(tester);
    await tapText(tester, Strings.getStarted);
    await tapText(tester, Strings.continueLabel);
    expect(find.text(Strings.unitsTitle), findsOneWidget);
    expect(find.bySemanticsLabel(Strings.a11yStepOf(3, 4)), findsOneWidget);
    expect(find.text(Strings.unitsWeekStartNote), findsOneWidget);
    // Monday and Sunday only (D84).
    expect(find.text('Saturday'), findsNothing);
    expect(
      tester.getSemantics(find.text('kg')),
      isSemantics(isSelected: true, isButton: true),
    );

    await tapText(tester, 'lb');
    await tapText(tester, 'mi');
    await tapText(tester, Strings.sunday);
    expect(
      tester.getSemantics(find.text('lb')),
      isSemantics(isSelected: true, isButton: true),
    );
    final s = await db(tester, r.settings.load);
    expect(
      (s.weightUnit, s.distanceUnit, s.weekStart),
      (WeightUnit.lb, DistanceUnit.mi, WeekStart.sun),
    );

    await tapText(tester, Strings.continueLabel);
    expect(find.text(Strings.startTitle), findsOneWidget);
    expect(find.bySemanticsLabel(Strings.a11yStepOf(4, 4)), findsOneWidget);
    expect(find.text(Strings.skip), findsNothing);
    await tapText(tester, Strings.startEmpty);
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    expect((await keys(tester, r))['firstRunDone'], 'true');

    // Settings shows the choices.
    await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
    await settle(tester);
    await tapText(tester, Strings.navSettings);
    for (final label in [Strings.unitPounds, Strings.unitMi, Strings.weekSun]) {
      await reveal(tester, find.text(label));
      expect(
        tester.getSemantics(find.text(label)),
        isSemantics(isSelected: true, isButton: true),
        reason: label,
      );
    }
  });

  testWidgets('every step after Welcome goes back one step (RUN-1)', (
    tester,
  ) async {
    await openFlow(tester);
    await tapText(tester, Strings.getStarted);
    await tapText(tester, Strings.continueLabel);
    await tapText(tester, Strings.continueLabel);
    await tapText(tester, Strings.loadPresets);
    expect(find.text(Strings.presetsFirstRunTitle), findsOneWidget);
    await back(tester);
    expect(find.text(Strings.startTitle), findsOneWidget);
    await back(tester);
    expect(find.text(Strings.unitsTitle), findsOneWidget);
    await back(tester);
    expect(find.text(Strings.lookTitle), findsOneWidget);
    await back(tester);
    expect(find.text(Strings.getStarted), findsOneWidget);
  });

  testWidgets('Units: Skip keeps the preselected values and ends the flow '
      '(RUN-3)', (tester) async {
    final r = await openFlow(tester);
    await tapText(tester, Strings.getStarted);
    await tapText(tester, Strings.continueLabel);
    await tapText(tester, Strings.sunday);
    await tapText(tester, Strings.skip);
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    expect((await keys(tester, r))['firstRunDone'], 'true');
    expect((await db(tester, r.settings.load)).weekStart, WeekStart.sun);
  });

  testWidgets('Load presets: Choose presets (62) adds the items and ends on '
      'Home with data (RUN-5, RUN-6, PRE-10)', (tester) async {
    useTallView(tester);
    final r = await openFlow(tester);
    await tapText(tester, Strings.getStarted);
    await tapText(tester, Strings.continueLabel);
    await tapText(tester, Strings.continueLabel);
    await tapText(tester, Strings.loadPresets);
    await tester.runAsync(() async {
      await tester.tap(find.text('Add 34 items'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settle(tester);
    // Home without workouts but with exercises: "Log an exercise" (the
    // presets add no workouts, so screen 1 has nothing to list yet).
    expect(find.text(Strings.logAnExercise), findsOneWidget);
    expect(find.text(Strings.addFirstExercise), findsNothing);
    expect((await keys(tester, r))['firstRunDone'], 'true');
    final exercises = await db(
      tester,
      () async => (await r.db.select(r.db.exercises).get()).length,
    );
    expect(exercises, greaterThan(0));
  });

  testWidgets('release builds: Settings has no Help card and no Replay '
      'tutorial (FIX-47)', (tester) async {
    useTallView(tester);
    await openFlow(
      tester,
      location: Routes.settings,
      seed: (r) => r.install.setFirstRunDone(),
    );
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text(Strings.privacyPolicy),
      300,
      scrollable: list,
    );
    expect(find.text(Strings.privacyPolicy), findsOneWidget);
    expect(
      find.text(Strings.settingsHelp.toUpperCase(), skipOffstage: false),
      findsNothing,
    );
    expect(
      find.text(Strings.replayTutorial, skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('debug builds: Settings > Help > Replay tutorial resets the '
      'hints, reopens the flow, deletes nothing; Back returns to Settings '
      '(RUN-8, FIX-47)', (tester) async {
    useTallView(tester);
    final r = await openFlow(
      tester,
      location: Routes.settings,
      replayTutorial: true,
      seed: (r) async {
        await r.install.setFirstRunDone();
        final c = await r.categories.create('Legs');
        await r.exercises.create(name: 'Squat', categoryId: c.id);
        Future<void> put(String k, String v) => r.db
            .into(r.db.settings)
            .insertOnConflictUpdate(SettingsCompanion.insert(key: k, value: v));
        await put(DriftInstallStateRepository.hintsSeenKey, 'H1');
        await put(DriftInstallStateRepository.backupHintSnoozedUntilKey, '1');
        await put('lastExportAt', '5');
      },
    );
    // Below the SUPPORT card (SUP-1) even in the tall view.
    await tester.scrollUntilVisible(
      find.text(Strings.replayTutorialNote),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(Strings.replayTutorialNote), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(Strings.replayTutorial)).dy,
      greaterThan(tester.getTopLeft(find.text(Strings.loadPresets)).dy),
    );

    await tester.runAsync(() async {
      await tester.tap(find.text(Strings.replayTutorial));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await settle(tester);
    expect(find.text(Strings.getStarted), findsOneWidget);
    final k = await keys(tester, r);
    expect(k.containsKey(DriftInstallStateRepository.hintsSeenKey), isFalse);
    expect(
      k.containsKey(DriftInstallStateRepository.backupHintSnoozedUntilKey),
      isFalse,
    );
    expect(k['lastExportAt'], '5');
    expect(
      await db(
        tester,
        () async => (await r.db.select(r.db.exercises).get()).length,
      ),
      1,
    );

    // Units start from the current settings on a replay.
    await tapText(tester, Strings.getStarted);
    await tapText(tester, Strings.continueLabel);
    expect(
      tester.getSemantics(find.text('kg')),
      isSemantics(isSelected: true, isButton: true),
    );
    await back(tester);
    await back(tester);
    // System Back on Welcome returns to Settings.
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    await navigator.maybePop();
    await settle(tester);
    expect(find.text(Strings.replayTutorial), findsOneWidget);
  });
}
