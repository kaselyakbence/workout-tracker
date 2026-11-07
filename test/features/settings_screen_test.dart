import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/app_info.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/providers.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/settings/appearance.dart';
import 'package:workoutlog/shared/widgets/theme_choice.dart';

import '../helpers/fake_app_icon_switcher.dart';
import '../helpers/fake_link_opener.dart';
import '../helpers/pump_app.dart';

void main() {
  group('About (PRIV-1 to PRIV-3, wireframe 84)', () {
    Future<void> showAbout(WidgetTester tester) async {
      await tester.scrollUntilVisible(
        find.text(Strings.versionLine(AppInfo.version, AppInfo.build)),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the policy row and the version from the build', (
      tester,
    ) async {
      await pumpApp(tester, location: Routes.settings);
      await showAbout(tester);
      expect(find.text(Strings.settingsAbout.toUpperCase()), findsOneWidget);
      expect(find.text(Strings.privacyPolicy), findsOneWidget);
      expect(find.text(Strings.opensInBrowser), findsOneWidget);
      expect(
        find.text('Version ${AppInfo.version} (${AppInfo.build})'),
        findsOneWidget,
      );
      expect(find.text(Strings.appName), findsOneWidget);
      // PRIV-3: the Legal notice row ships off.
      expect(find.text(Strings.legalNotice), findsNothing);
    });

    testWidgets('Privacy policy opens the configured URL', (tester) async {
      final links = FakeLinkOpener();
      await pumpApp(tester, location: Routes.settings, links: links);
      await showAbout(tester);
      await tester.tap(find.text(Strings.privacyPolicy));
      await tester.pumpAndSettle();
      expect(links.opened, [Uri.parse(AppInfo.privacyPolicyUrl)]);
      expect(find.text(Strings.linkFailed), findsNothing);
    });

    testWidgets('says so when no browser can open the link', (tester) async {
      await pumpApp(
        tester,
        location: Routes.settings,
        links: FakeLinkOpener(succeeds: false),
      );
      await showAbout(tester);
      await tester.tap(find.text(Strings.privacyPolicy));
      await tester.pumpAndSettle();
      expect(find.text(Strings.linkFailed), findsOneWidget);
    });

    testWidgets('with the flag on, Legal notice opens its page', (
      tester,
    ) async {
      await pumpApp(tester, location: Routes.settings, legalNotice: true);
      await tester.scrollUntilVisible(
        find.text(Strings.legalNotice),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text(Strings.legalNotice));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.legalNotice));
      await tester.pumpAndSettle();
      expect(find.text(Strings.legalNoticeBody), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.backToSettings));
      await tester.pumpAndSettle();
      expect(find.text(Strings.privacyPolicy), findsOneWidget);
    });
  });

  testWidgets('the compact Appearance card: the Theme row names the '
      'selection, "Follows your phone" only with System (THEME-13)', (
    tester,
  ) async {
    useTallView(tester);
    await pumpApp(tester, location: Routes.settings);
    await tester.tap(
      find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.forest)),
    );
    await settle(tester);
    expect(find.text(Strings.themeName(ThemeId.forest)), findsNWidgets(2));
    expect(find.text(Strings.themeName(ThemeId.cobalt)), findsOneWidget);
    expect(
      tester.getSemantics(
        find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.forest)),
      ),
      isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
    );
    await tester.tap(find.text(Strings.modeDark));
    await settle(tester);
    expect(find.text(Strings.modeFollowsPhone), findsNothing);
    await tester.tap(find.text(Strings.modeSystem));
    await settle(tester);
    expect(find.text(Strings.modeFollowsPhone), findsOneWidget);
  });

  testWidgets('shows the defaults (section 13)', (tester) async {
    useTallView(tester);
    await pumpApp(tester, location: Routes.settings);
    // THEME-13 (boards 100, 101): the compact card, no mood lines.
    expect(find.text(Strings.modeFollowsPhone), findsOneWidget);
    expect(find.text(Strings.modeHint), findsNothing);
    expect(find.text(Strings.themeTagline(ThemeId.cobalt)), findsNothing);
    expect(find.byType(ThemeTile), findsNWidgets(ThemeId.values.length));
    expect(find.text(Strings.themeName(ThemeId.cobalt)), findsNWidgets(2));
    expect(
      tester.getSemantics(find.text(Strings.modeSystem)),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(
        find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.cobalt)),
      ),
      isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
    );
    expect(find.text('01:45'), findsOneWidget);
    expect(find.text('3 days'), findsOneWidget);
    expect(
      tester.getSemantics(find.text(Strings.unitKilograms)),
      isSemantics(isSelected: true),
    );
  });

  group('the app icon follows the theme (ICON-5, ICON-6)', () {
    late ProviderContainer container;

    Future<FakeAppIconSwitcher> openSettings(WidgetTester tester) async {
      useTallView(tester);
      final icons = FakeAppIconSwitcher(ThemeId.cobalt);
      container = await pumpApp(tester, icons: icons);
      unawaited(container.read(routerProvider).push(Routes.settings));
      await settle(tester);
      return icons;
    }

    Future<void> tap(WidgetTester tester, Finder f) async {
      await reveal(tester, f);
      await tester.tap(f);
      await settle(tester);
    }

    Future<void> leave(WidgetTester tester) async {
      await tester.tap(find.bySemanticsLabel(Strings.a11yBack));
      await settle(tester);
    }

    testWidgets('theme taps never switch it; leaving Settings shows the '
        'notice once, then switches to the last theme tapped', (tester) async {
      final icons = await openSettings(tester);
      await tap(
        tester,
        find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.blush)),
      );
      await tap(
        tester,
        find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.forest)),
      );
      expect(icons.selected, isEmpty);

      await leave(tester);
      expect(find.text(Strings.iconNoticeBody), findsOneWidget);
      expect(find.text(Strings.navSettings), findsWidgets);
      expect(icons.selected, isEmpty);
      await tester.tap(find.text(Strings.ok));
      await settle(tester);
      expect(icons.selected, [ThemeId.forest]);
      expect(find.text(Strings.iconNoticeBody), findsNothing);
      expect(find.text(Strings.homeEmptyTitle), findsOneWidget);

      // The second switch has no notice; system Back leaves the same way.
      final install = container.read(installStateRepositoryProvider);
      expect(await db(tester, install.iconNoticeSeen), isTrue);
      unawaited(container.read(routerProvider).push(Routes.settings));
      await settle(tester);
      await tap(
        tester,
        find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.cobalt)),
      );
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text(Strings.iconNoticeBody), findsNothing);
      expect(icons.selected, [ThemeId.forest, ThemeId.cobalt]);
      expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    });

    testWidgets('a Mode change, or the same theme, leaves the icon alone '
        '(ICON-1)', (tester) async {
      final icons = await openSettings(tester);
      await tap(tester, find.text(Strings.modeLight));
      await tap(
        tester,
        find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.blush)),
      );
      await tap(
        tester,
        find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.cobalt)),
      );
      await leave(tester);
      expect(find.text(Strings.iconNoticeBody), findsNothing);
      expect(icons.selected, isEmpty);
      expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    });
  });

  testWidgets('every control persists and applies immediately', (tester) async {
    useTallView(tester);
    final container = await pumpApp(tester, location: Routes.settings);
    final repo = container.read(settingsRepositoryProvider);
    Future<AppSettings> saved() => db(tester, repo.load);
    Future<void> tap(Finder f) async {
      await reveal(tester, f);
      await tester.tap(f);
      await settle(tester);
    }

    await tap(find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.blush)));
    expect((await saved()).themeId, ThemeId.blush);

    await tap(find.text(Strings.modeLight));
    expect((await saved()).mode, ModeSetting.light);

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
  });

  testWidgets('steppers stop at their limits (SET-3, SET-4)', (tester) async {
    useTallView(tester);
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
    await reveal(tester, find.text(Strings.titleHiddenItems));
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
