import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/motion.dart';
import 'package:workoutlog/domain/settings/appearance.dart';

void main() {
  group('migrateMode (THEME-2)', () {
    test('a stored dark or light keeps its value', () {
      expect(AppearanceRules.migrateMode('dark'), ModeSetting.dark);
      expect(AppearanceRules.migrateMode('light'), ModeSetting.light);
    });

    test('a stored system stays System', () {
      expect(AppearanceRules.migrateMode('system'), ModeSetting.system);
    });

    test('nothing stored, or an unreadable value, becomes System', () {
      expect(AppearanceRules.migrateMode(null), ModeSetting.system);
      expect(AppearanceRules.migrateMode('lime'), ModeSetting.system);
    });
  });

  group('isDark', () {
    test('Light and Dark ignore the phone', () {
      for (final phoneDark in [false, true]) {
        expect(
          AppearanceRules.isDark(ModeSetting.dark, phoneDark: phoneDark),
          isTrue,
        );
        expect(
          AppearanceRules.isDark(ModeSetting.light, phoneDark: phoneDark),
          isFalse,
        );
      }
    });

    test('System follows the phone', () {
      expect(
        AppearanceRules.isDark(ModeSetting.system, phoneDark: true),
        isTrue,
      );
      expect(
        AppearanceRules.isDark(ModeSetting.system, phoneDark: false),
        isFalse,
      );
    });
  });

  test('defaults: Cobalt and System (THEME-1, THEME-2)', () {
    expect(ThemeId.defaultValue, ThemeId.cobalt);
    expect(ModeSetting.defaultValue, ModeSetting.system);
    expect(ThemeId.values.map((t) => t.name), [
      'cobalt',
      'blush',
      'forest',
      'neon',
    ]);
  });

  group('motion (ANIM-5, ANIM-10)', () {
    test('a theme change cross-fades in 220 ms', () {
      expect(AppMotion.themeChange, const Duration(milliseconds: 220));
    });

    test('reduced motion removes it', () {
      expect(
        AppMotion.orNone(AppMotion.themeChange, reduced: true),
        Duration.zero,
      );
      expect(
        AppMotion.orNone(AppMotion.themeChange, reduced: false),
        AppMotion.themeChange,
      );
    });
  });
}
