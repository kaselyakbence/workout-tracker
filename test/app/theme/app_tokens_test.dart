import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/theme/app_text.dart';
import 'package:workoutlog/app/theme/app_theme.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';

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

  // DESIGN_TOKENS: text 4.5:1. Checked on every background text sits on.
  group('contrast', () {
    for (final (name, t) in [
      ('dark', AppTokens.dark),
      ('light', AppTokens.light),
    ]) {
      final backgrounds = {
        'bg': t.bg,
        'surface': t.surface,
        'surfaceDeep': t.surfaceDeep,
        'track': t.track,
      };
      final foregrounds = {
        'text': t.text,
        'muted': t.muted,
        'primaryText': t.primaryText,
        'dangerText': t.dangerText,
      };
      for (final fg in foregrounds.entries) {
        for (final bg in backgrounds.entries) {
          test('$name ${fg.key} on ${bg.key} >= 4.5', () {
            expect(contrast(fg.value, bg.value), greaterThanOrEqualTo(4.5));
          });
        }
      }
      test('$name onPrimary on primary >= 4.5', () {
        expect(contrast(t.onPrimary, t.primary), greaterThanOrEqualTo(4.5));
      });
    }
  });
}
