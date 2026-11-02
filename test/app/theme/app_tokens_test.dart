import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/theme/app_text.dart';
import 'package:workoutlog/app/theme/app_theme.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/domain/settings/appearance.dart';

/// WCAG contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('buildAppTheme', () {
    for (final brightness in Brightness.values) {
      test('$brightness exposes both theme extensions', () {
        final theme = buildAppTheme(brightness);
        expect(theme.brightness, brightness);
        final tokens = theme.extension<AppTokens>()!;
        expect(
          tokens,
          same(
            brightness == Brightness.dark ? AppTokens.dark : AppTokens.light,
          ),
        );
        expect(theme.extension<AppText>(), isNotNull);
        expect(theme.scaffoldBackgroundColor, tokens.bg);
        expect(theme.colorScheme.primary, tokens.primary);
      });
    }

    test('dark and light differ in background', () {
      expect(AppTokens.dark.bg, isNot(AppTokens.light.bg));
    });

    test('lerp endpoints return the two token sets', () {
      expect(AppTokens.dark.lerp(AppTokens.light, 0).bg, AppTokens.dark.bg);
      expect(AppTokens.dark.lerp(AppTokens.light, 1).bg, AppTokens.light.bg);
    });

    test('stat values use primaryText, not the raw primary', () {
      final light = AppText.from(AppTokens.light);
      expect(light.statValue.color, AppTokens.light.primaryText);
    });
  });

  // THEME-5: every pair, all six palettes. Fails the build below target.
  group('contrast (THEME-5)', () {
    for (final id in ThemeId.values) {
      for (final dark in [false, true]) {
        final t = AppTokens.of(id, dark: dark);
        final name = '${id.name} ${dark ? 'dark' : 'light'}';
        final pairs = <(String, Color, Color, double)>[
          ('text on bg', t.text, t.bg, 4.5),
          ('text on surface', t.text, t.surface, 4.5),
          ('muted on bg', t.muted, t.bg, 4.5),
          ('muted on surface', t.muted, t.surface, 4.5),
          ('primary on bg', t.primary, t.bg, 3),
          ('primary on surface', t.primary, t.surface, 3),
          ('onPrimary on primary', t.onPrimary, t.primary, 4.5),
          ('primaryText on bg', t.primaryText, t.bg, 4.5),
          ('primaryText on tint', t.primaryText, t.tint, 4.5),
          // The per-mode extras (Q63) on what they sit on.
          ('dangerText on bg', t.dangerText, t.bg, 4.5),
          ('dangerText on surface', t.dangerText, t.surface, 4.5),
        ];
        for (final (pair, fg, bg, target) in pairs) {
          test('$name $pair >= $target', () {
            expect(contrast(fg, bg), greaterThanOrEqualTo(target));
          });
        }
      }
    }
  });

  test('of() picks the palette of the theme and mode', () {
    expect(AppTokens.of(ThemeId.blush, dark: true), same(AppTokens.blushDark));
    expect(
      AppTokens.of(ThemeId.forest, dark: false),
      same(AppTokens.forestLight),
    );
    expect(AppTokens.dark, same(AppTokens.cobaltDark));
    expect(AppTokens.light, same(AppTokens.cobaltLight));
  });

  test('buildAppTheme uses the given theme', () {
    final theme = buildAppTheme(Brightness.light, theme: ThemeId.blush);
    expect(theme.extension<AppTokens>(), same(AppTokens.blushLight));
    expect(theme.colorScheme.primary, AppTokens.blushLight.primary);
  });

  test('the lime look is gone (THEME-1)', () {
    const lime = Color(0xFFC8F25C);
    for (final id in ThemeId.values) {
      for (final dark in [false, true]) {
        expect(
          AppTokens.of(id, dark: dark).roles.values,
          isNot(contains(lime)),
        );
      }
    }
  });

  test('the perfect streak marks in primaryText are primary in every dark '
      'palette (THEME-10)', () {
    for (final id in ThemeId.values) {
      final dark = AppTokens.of(id, dark: true);
      expect(dark.primaryText, dark.primary, reason: id.name);
    }
  });
}
