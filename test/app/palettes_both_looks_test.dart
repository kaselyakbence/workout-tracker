import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/app_drawer.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/ads.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/appearance.dart';

import '../helpers/fake_ads_gateway.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'app_shell_test.dart' show openDrawer;

/// THEME-11, LOOK-5: Home, Log, Exercises, Settings and the menu in all six
/// palettes, with ads on and off. Each screen draws the stored palette, and
/// the palette changes no layout: every probe sits where it sits in Cobalt
/// dark, with ads off and with ads on.
void main() {
  final separator = find.byKey(const ValueKey('bannerSeparator'));
  late String benchId;

  Future<TestRepos> seeded(
    WidgetTester tester, {
    required ThemeId theme,
    required ModeSetting mode,
    required bool ads,
  }) => tester
      .runAsync(() async {
        final r = TestRepos.over(
          openTestDb(),
          FakeClock(DateTime(2026, 10, 12, 17)),
        );
        benchId = (await r.exercises.create(name: 'Bench Press')).id;
        final d = await r.entries.addDraftSet(
          exerciseId: benchId,
          set: const SetData(reps: 8, weightKg: 40),
          performedAt: at(2026, 10, 12, 15),
        );
        await r.entries.finishDraft(d.entry.id);
        await r.seeAllHints();
        await r.settings.setThemeId(theme);
        await r.settings.setMode(mode);
        if (!ads) await r.install.setAdsRemoved(true);
        return r;
      })
      .then((r) => r!);

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  AppTokens tokensOf(WidgetTester tester, Finder f) =>
      Theme.of(tester.element(f.first)).extension<AppTokens>()!;

  // Each screen: where it opens (null: Bench Press's Log), what to open
  // there (the menu), and a probe whose place must not depend on the
  // palette.
  final screens = <String, ({String? location, bool menu, Finder probe})>{
    'Home': (
      location: Routes.home,
      menu: false,
      probe: find.text('Bench Press'),
    ),
    'Exercises': (
      location: Routes.exercises,
      menu: false,
      probe: find.text('Bench Press'),
    ),
    'Log': (location: null, menu: false, probe: find.text(Strings.tabLog)),
    'Settings': (
      location: Routes.settings,
      menu: false,
      probe: find.text(Strings.settingsAppearance.toUpperCase()),
    ),
    'Menu': (location: Routes.home, menu: true, probe: find.byType(AppDrawer)),
  };

  for (final MapEntry(key: name, value: s) in screens.entries) {
    testWidgets('$name in all six palettes, ads off and on', (tester) async {
      final where = <bool, Rect>{};
      for (final ads in [false, true]) {
        for (final theme in ThemeId.values) {
          for (final dark in [true, false]) {
            final r = await seeded(
              tester,
              theme: theme,
              mode: dark ? ModeSetting.dark : ModeSetting.light,
              ads: ads,
            );
            await pumpApp(
              tester,
              db: r.db,
              clock: r.clock,
              ads: ads
                  ? FakeAdsGateway(
                      banners: [
                        const BannerReady(
                          heightDp: 56,
                          creative: AdCreative.first,
                        ),
                      ],
                    )
                  : FakeAdsGateway(),
              location: s.location ?? Routes.exercise(benchId),
            );
            if (s.menu) await openDrawer(tester);
            final reason =
                '$name ${theme.name} ${dark ? 'dark' : 'light'} '
                'ads ${ads ? 'on' : 'off'}';
            expect(
              tokensOf(tester, s.probe),
              AppTokens.of(theme, dark: dark),
              reason: reason,
            );
            // The slot shows with ads on, except behind the menu (ADS-14).
            expect(
              separator,
              ads && !s.menu ? findsOneWidget : findsNothing,
              reason: reason,
            );
            final rect = tester.getRect(s.probe.first);
            expect(rect, where.putIfAbsent(ads, () => rect), reason: reason);
            expect(tester.takeException(), isNull, reason: reason);
            await unmount(tester);
          }
        }
      }
    });
  }
}
