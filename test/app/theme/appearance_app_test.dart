import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/app.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_theme.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/data/providers.dart';
import 'package:workoutlog/domain/settings/appearance.dart';

import '../../helpers/pump_app.dart';

/// THEME-2, THEME-6, ANIM-5: the theme and Mode reach the whole app.
void main() {
  AppTokens tokensOf(WidgetTester tester) =>
      tester.element(find.byType(Scaffold).first).tokens;

  for (final phone in Brightness.values) {
    testWidgets('System follows a $phone phone', (tester) async {
      await pumpApp(tester, location: Routes.settings, phone: phone);
      expect(
        tokensOf(tester),
        same(phone == Brightness.dark ? AppTokens.dark : AppTokens.light),
      );
    });
  }

  testWidgets('a theme change cross-fades in 220 ms and persists', (
    tester,
  ) async {
    final container = await pumpApp(tester, location: Routes.settings);
    final repo = container.read(settingsRepositoryProvider);
    expect(tokensOf(tester).bg, AppTokens.cobaltDark.bg);

    await db(tester, () => repo.setThemeId(ThemeId.forest));
    await tester.pump(); // the stream delivers the new setting
    await tester.pump(); // MaterialApp starts the theme animation
    await tester.pump(const Duration(milliseconds: 110));
    final mid = tokensOf(tester).bg;
    expect(mid, isNot(AppTokens.cobaltDark.bg));
    expect(mid, isNot(AppTokens.forestDark.bg));

    await tester.pump(const Duration(milliseconds: 120));
    expect(tokensOf(tester), same(AppTokens.forestDark));
    expect((await db(tester, repo.load)).themeId, ThemeId.forest);
  });

  testWidgets('with reduced motion the change is instant', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final container = await pumpApp(tester, location: Routes.settings);

    await db(
      tester,
      () =>
          container.read(settingsRepositoryProvider).setThemeId(ThemeId.blush),
    );
    await tester.pump();
    await tester.pump();
    expect(tokensOf(tester), same(AppTokens.blushDark));
  });

  testWidgets('the system bar icons follow the mode (THEME-6)', (tester) async {
    final container = await pumpApp(tester, location: Routes.settings);
    SystemUiOverlayStyle style() => tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byWidgetPredicate(
            (w) =>
                w is AnnotatedRegion<SystemUiOverlayStyle> &&
                w.value.systemNavigationBarColor != null,
          ),
        )
        .value;

    expect(style().statusBarIconBrightness, Brightness.light);
    expect(style().systemNavigationBarIconBrightness, Brightness.light);
    expect(style().systemNavigationBarColor, AppTokens.cobaltDark.bg);

    await db(
      tester,
      () =>
          container.read(settingsRepositoryProvider).setMode(ModeSetting.light),
    );
    await tester.pumpAndSettle();
    expect(style().statusBarIconBrightness, Brightness.dark);
    expect(style().systemNavigationBarIconBrightness, Brightness.dark);
    expect(style().systemNavigationBarColor, AppTokens.cobaltLight.bg);
  });

  test('systemBarsStyle picks icon brightness from the palette', () {
    for (final id in ThemeId.values) {
      expect(
        systemBarsStyle(AppTokens.of(id, dark: true)).statusBarIconBrightness,
        Brightness.light,
      );
      expect(
        systemBarsStyle(AppTokens.of(id, dark: false)).statusBarIconBrightness,
        Brightness.dark,
      );
    }
  });
}
