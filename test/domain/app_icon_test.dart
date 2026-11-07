import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/app_icon.dart';
import 'package:workoutlog/domain/settings/appearance.dart';

void main() {
  group('AppIconRules.aliasFor (ICON-1, ICON-4)', () {
    test('one alias per theme, all different', () {
      final aliases = ThemeId.values.map(AppIconRules.aliasFor).toSet();
      expect(aliases, {
        'LauncherCobalt',
        'LauncherBlush',
        'LauncherForest',
        'LauncherNeon',
      });
    });

    test('themeOfAlias reverses it and rejects anything else', () {
      for (final t in ThemeId.values) {
        expect(AppIconRules.themeOfAlias(AppIconRules.aliasFor(t)), t);
      }
      expect(AppIconRules.themeOfAlias('MainActivity'), isNull);
      expect(AppIconRules.themeOfAlias(null), isNull);
    });
  });

  group('AppIconRules.onConfirm (ICON-5, ICON-6, RUN-12)', () {
    IconChange decide({
      ThemeId theme = ThemeId.blush,
      ThemeId? enabled = ThemeId.cobalt,
      bool inSettings = true,
      bool noticeSeen = false,
    }) => AppIconRules.onConfirm(
      theme: theme,
      enabled: enabled,
      inSettings: inSettings,
      noticeSeen: noticeSeen,
    );

    test('nothing when the icon already matches', () {
      expect(decide(theme: ThemeId.cobalt), IconChange.none);
      expect(
        decide(theme: ThemeId.forest, enabled: ThemeId.forest),
        IconChange.none,
      );
    });

    test('nothing where the platform has no icons', () {
      expect(decide(enabled: null), IconChange.none);
      expect(decide(enabled: null, inSettings: false), IconChange.none);
    });

    test('Settings: the notice before the first switch only', () {
      expect(decide(), IconChange.noticeThenSwitch);
      expect(decide(noticeSeen: true), IconChange.switchIcon);
    });

    test('the first run switches without the notice', () {
      expect(decide(inSettings: false), IconChange.switchIcon);
      expect(
        decide(inSettings: false, noticeSeen: true),
        IconChange.switchIcon,
      );
    });
  });
}
