import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/app_drawer.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/app_info.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/settings/appearance.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_app_icon_switcher.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

typedef Step = Future<void> Function(WidgetTester tester);

/// Phase W8: TalkBack on the controls sprint 6 added (the theme cards, the
/// Mode switch, the Remove ads row above the line, the icon notice), in each
/// of the six palettes, with ads allowed (no banner loaded).
void main() {
  Future<void> expectGuidelines(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
  }

  Future<void> open(
    WidgetTester tester,
    String route, {
    ThemeId theme = ThemeId.cobalt,
    ModeSetting mode = ModeSetting.dark,
    FakeAppIconSwitcher? icons,
  }) async {
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    await tester.runAsync(() async {
      await r.settings.setThemeId(theme);
      await r.settings.setMode(mode);
      await r.seeAllHints();
    });
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: route,
      icons: icons,
    );
    await settle(tester);
  }

  final states = <(String, String, Step)>[
    ('Settings: Appearance card', Routes.settings, (t) async {}),
    ('Pick your look', Routes.firstRunLook, (t) async {}),
    // Review round: the About rows (PRIV-1, board 84) at the end of Settings.
    (
      'Settings: About rows',
      Routes.settings,
      (t) async {
        await reveal(t, find.text(Strings.appName));
        expect(find.text(Strings.privacyPolicy).hitTestable(), findsOneWidget);
      },
    ),
    (
      'Menu with Remove ads above the line',
      Routes.home,
      (t) async {
        await t.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
        await settle(t);
        expect(find.byType(AppDrawer), findsOneWidget);
      },
    ),
  ];

  for (final theme in ThemeId.values) {
    for (final mode in [ModeSetting.dark, ModeSetting.light]) {
      final look = '${theme.name} ${mode.name}';
      for (final (name, route, step) in states) {
        testWidgets('$name meets the a11y guidelines ($look)', (tester) async {
          final handle = tester.ensureSemantics();
          await open(tester, route, theme: theme, mode: mode);
          await step(tester);
          await expectGuidelines(tester);
          handle.dispose();
        });
      }

      testWidgets('icon notice meets the a11y guidelines ($look)', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await open(
          tester,
          Routes.settings,
          theme: theme,
          mode: mode,
          icons: FakeAppIconSwitcher(
            ThemeId.values.firstWhere((t) => t != theme),
          ),
        );
        await tester.tap(find.bySemanticsLabel(Strings.a11yBack));
        await settle(tester);
        expect(find.text(Strings.ok), findsOneWidget);
        await expectGuidelines(tester);
        handle.dispose();
      });
    }
  }

  group('control semantics (W8)', () {
    for (final route in [Routes.settings, Routes.firstRunLook]) {
      testWidgets('theme cards on $route: one checked radio per theme, '
          'with a tap action', (tester) async {
        final handle = tester.ensureSemantics();
        await open(tester, route, theme: ThemeId.blush);
        for (final id in ThemeId.values) {
          expect(
            tester.getSemantics(
              find.bySemanticsLabel(RegExp('^${Strings.themeCardLabel(id)}')),
            ),
            isSemantics(
              hasCheckedState: true,
              isChecked: id == ThemeId.blush,
              isInMutuallyExclusiveGroup: true,
              hasTapAction: true,
            ),
          );
        }
        handle.dispose();
      });

      testWidgets('Mode switch on $route: selected segment, buttons with a '
          'tap action', (tester) async {
        final handle = tester.ensureSemantics();
        await open(tester, route, mode: ModeSetting.system);
        for (final (label, value) in [
          (Strings.modeLight, ModeSetting.light),
          (Strings.modeDark, ModeSetting.dark),
          (Strings.modeSystem, ModeSetting.system),
        ]) {
          expect(
            tester.getSemantics(find.bySemanticsLabel(label)),
            isSemantics(
              isButton: true,
              isSelected: value == ModeSetting.system,
              isInMutuallyExclusiveGroup: true,
              hasTapAction: true,
            ),
          );
        }
        handle.dispose();
      });
    }

    testWidgets('About rows: Privacy policy is one button with its hint and a '
        'tap action; the version is read with the app name', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester, Routes.settings);
      await reveal(tester, find.text(Strings.appName));
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(RegExp('^${Strings.privacyPolicy}')),
        ),
        isSemantics(
          label: '${Strings.privacyPolicy}\n${Strings.opensInBrowser}',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(RegExp('^${Strings.appName}')),
        ),
        isSemantics(
          label:
              '${Strings.appName}\n'
              '${Strings.versionLine(AppInfo.version, AppInfo.build)}',
        ),
      );
      handle.dispose();
    });

    testWidgets('Remove ads row: a labelled switch with a tap action, read '
        'before Settings', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester, Routes.home);
      await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
      await settle(tester);
      final row = tester.getSemantics(
        find.bySemanticsLabel(RegExp('^${Strings.removeAds}')),
      );
      expect(row.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      final removeAds = row.rect.bottom;
      final settings = tester.getSemantics(
        find.descendant(
          of: find.byType(AppDrawer),
          matching: find.bySemanticsLabel(Strings.navSettings),
        ),
      );
      // Reading order follows the layout: Remove ads, the line, Settings.
      expect(
        tester.getRect(find.text(Strings.removeAds)).bottom,
        lessThan(tester.getRect(find.text(Strings.navSettings).last).top),
      );
      expect(removeAds, greaterThan(0));
      expect(
        settings.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );
      handle.dispose();
    });
  });
}
