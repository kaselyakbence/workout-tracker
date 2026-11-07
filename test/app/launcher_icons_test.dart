import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/app_icon.dart';
import 'package:workoutlog/domain/settings/appearance.dart';

/// The Android launcher icons match the rules (ICON-4, ICON-9, ICON-10):
/// one alias per theme with Cobalt the only one enabled, the Kotlin list
/// equal to [AppIconRules.aliasFor], and the tile and glyph colours of
/// board 95.
void main() {
  const res = 'android/app/src/main/res';
  String read(String path) => File(path).readAsStringSync();

  const suffix = {
    ThemeId.cobalt: '',
    ThemeId.blush: '_blush',
    ThemeId.forest: '_forest',
    ThemeId.neon: '_neon',
  };
  // Tile (the light-mode primary; Neon lime) and glyph (ICON-9, ICON-10).
  const colours = {
    ThemeId.cobalt: ('#2457E6', '#FFFFFF'),
    ThemeId.blush: ('#D6336C', '#FFFFFF'),
    ThemeId.forest: ('#1B6B47', '#FFFFFF'),
    ThemeId.neon: ('#C8F25C', '#0E0F11'),
  };

  test('one alias per theme in the manifest, Cobalt alone enabled', () {
    final manifest = read('android/app/src/main/AndroidManifest.xml');
    final aliases = RegExp(
      r'<activity-alias\s+android:name="\.(\w+)"[^>]*?'
      r'android:enabled="(true|false)"[^>]*?android:icon="@mipmap/(\w+)"',
    ).allMatches(manifest).map((m) => (m[1]!, m[2] == 'true', m[3]!));
    expect(aliases.map((a) => a.$1), ThemeId.values.map(AppIconRules.aliasFor));
    for (final (alias, enabled, icon) in aliases) {
      final theme = AppIconRules.themeOfAlias(alias)!;
      expect(enabled, theme == ThemeId.defaultValue, reason: alias);
      expect(icon, 'ic_launcher${suffix[theme]}', reason: alias);
    }
  });

  test('the Kotlin alias list equals AppIconRules.aliasFor', () {
    final kotlin = read(
      'android/app/src/main/kotlin/com/kaselyakbence/workouttracker/'
      'MainActivity.kt',
    );
    final list = RegExp(r'ALIASES = listOf\(([^)]*)\)').firstMatch(kotlin)![1]!;
    final names = RegExp(r'"(\w+)"').allMatches(list).map((m) => m[1]);
    expect(names, ThemeId.values.map(AppIconRules.aliasFor));
  });

  test('tile and glyph colours (ICON-9, ICON-10, board 95)', () {
    final backgrounds = read('$res/values/ic_launcher_background.xml');
    for (final theme in ThemeId.values) {
      final (tile, glyph) = colours[theme]!;
      final s = suffix[theme]!;
      expect(
        backgrounds,
        contains('<color name="ic_launcher_background$s">$tile</color>'),
        reason: theme.name,
      );
      final adaptive = read('$res/mipmap-anydpi-v26/ic_launcher$s.xml');
      expect(adaptive, contains('@color/ic_launcher_background$s"'));
      expect(adaptive, contains('@drawable/ic_launcher_foreground$s"'));
      expect(adaptive, contains('@drawable/ic_launcher_monochrome"'));
      final foreground = read('$res/drawable/ic_launcher_foreground$s.xml');
      expect(
        RegExp(r'strokeColor="(#\w+)"').allMatches(foreground).map((m) => m[1]),
        everyElement(glyph),
        reason: theme.name,
      );
      for (final dpi in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
        expect(
          File('$res/mipmap-$dpi/ic_launcher$s.png').existsSync(),
          isTrue,
          reason: '$dpi ${theme.name}',
        );
      }
    }
  });
}
