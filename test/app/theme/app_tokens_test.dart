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

  // THEME-5, THEME-15: every pair, all eight palettes. Fails the build below target.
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
          // Marks and lines (THEME-15): primary, or primaryText where
          // primary is a fill only.
          ('mark on bg', t.mark, t.bg, 3),
          ('mark on surface', t.mark, t.surface, 3),
          ('mark on tint', t.mark, t.tint, 3),
          ('onPrimary on primary', t.onPrimary, t.primary, 4.5),
          ('primaryText on bg', t.primaryText, t.bg, 4.5),
          ('primaryText on tint', t.primaryText, t.tint, 4.5),
          // The Weight graph's selected range and tap label (board 190).
          ('onTrack on track', t.onTrack, t.track, 4.5),
          ('text on track', t.text, t.track, 4.5),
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

  test('lime is Neon only, and Neon dark is the original look (THEME-14)', () {
    const lime = Color(0xFFC8F25C);
    for (final id in ThemeId.values) {
      for (final dark in [false, true]) {
        final t = AppTokens.of(id, dark: dark);
        expect(t.primary == lime, id == ThemeId.neon, reason: id.name);
      }
    }
    expect(AppTokens.neonDark.bg, const Color(0xFF0E0F11));
  });

  test('marks use primary wherever it has 3:1, else primaryText '
      '(THEME-15, LIGHT-4)', () {
    for (final id in ThemeId.values) {
      for (final dark in [false, true]) {
        final t = AppTokens.of(id, dark: dark);
        final neonLight = id == ThemeId.neon && !dark;
        expect(
          t.mark,
          neonLight ? t.primaryText : t.primary,
          reason: '${id.name} ${dark ? 'dark' : 'light'}',
        );
        if (!neonLight) {
          expect(contrast(t.primary, t.bg), greaterThanOrEqualTo(3));
        }
      }
    }
    expect(AppTokens.neonLight.mark, const Color(0xFF59780A));
    expect(
      contrast(AppTokens.neonLight.primary, AppTokens.neonLight.bg),
      lessThan(3),
    );
  });

  test('the perfect streak marks in primaryText are primary in every dark '
      'palette (THEME-10)', () {
    for (final id in ThemeId.values) {
      final dark = AppTokens.of(id, dark: true);
      expect(dark.primaryText, dark.primary, reason: id.name);
    }
  });
}
