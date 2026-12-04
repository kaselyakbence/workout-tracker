import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/domain/settings/appearance.dart';
import 'package:workoutlog/domain/settings/contrast.dart';

/// THEME-3: colours come from the palette roles only.
void main() {
  // THEME-4, THEME-16: the eight palettes equal palettes.json, role by role.
  final json =
      jsonDecode(File('docs/sprint7/palettes.json').readAsStringSync())
          as Map<String, dynamic>;
  final themes = json['themes'] as Map<String, dynamic>;
  for (final id in ThemeId.values) {
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      test('${id.name} $mode equals palettes.json', () {
        final expected =
            (themes[id.name] as Map<String, dynamic>)[mode]
                as Map<String, dynamic>;
        final tokens = AppTokens.of(id, dark: dark);
        expect(tokens.roles.keys.toList(), expected.keys.toList());
        for (final role in expected.entries) {
          final hex = (role.value as String).substring(1);
          expect(
            tokens.roles[role.key],
            Color(int.parse('FF$hex', radix: 16)),
            reason: '${id.name} $mode ${role.key}',
          );
        }
        expect(tokens.isDark, dark);
      });
    }
  }

  test('the json has exactly the four themes', () {
    expect(themes.keys, ThemeId.values.map((t) => t.name));
  });

  // WARN-3: the coral is one value per mode in every theme; its tint is the
  // page background mixed 12% (dark) or the surface mixed 10% (light) with
  // it; the line text needs 4.5:1 and the outline 3:1.
  group('warning coral (WARN-3)', () {
    int mix(Color base, Color coral, double share) {
      int ch(double a, double b) =>
          (a * 255 * (1 - share) + b * 255 * share).round();
      return 0xFF000000 |
          ch(base.r, coral.r) << 16 |
          ch(base.g, coral.g) << 8 |
          ch(base.b, coral.b);
    }

    for (final id in ThemeId.values) {
      for (final dark in [false, true]) {
        final mode = dark ? 'dark' : 'light';
        test('${id.name} $mode', () {
          final t = AppTokens.of(id, dark: dark);
          expect(
            t.warning,
            dark ? const Color(0xFFD9847C) : const Color(0xFFB03A32),
          );
          final expectedTint = dark
              ? mix(t.bg, t.warning, 0.12)
              : mix(t.surface, t.warning, 0.10);
          final tint = t.warningTint.toARGB32();
          for (final shift in [16, 8, 0]) {
            expect(
              ((tint >> shift) & 0xFF) - ((expectedTint >> shift) & 0xFF),
              inInclusiveRange(-1, 1),
              reason: 'tint channel $shift',
            );
          }
          final coral = t.warning.toARGB32();
          for (final (name, on) in [
            ('bg', t.bg),
            ('surface', t.surface),
            ('warningTint', t.warningTint),
          ]) {
            expect(
              ContrastRules.ratio(coral, on.toARGB32()),
              greaterThanOrEqualTo(4.5),
              reason: 'line text on $name',
            );
            expect(
              ContrastRules.ratio(coral, on.toARGB32()),
              greaterThanOrEqualTo(ContrastRules.markTarget),
              reason: 'outline on $name',
            );
          }
        });
      }
    }
  });

  // Colours are tokens: no literal outside the theme and the ad creatives
  // (THEME-9: the sample ads are not themed). `Colors.transparent` is not a
  // palette colour and stays allowed.
  test('no hard-coded colour in lib/ outside app/theme and app/ads', () {
    final literal = RegExp(
      r'\bColor\(|\bColor\.from(RGBO|ARGB)\(|\bColors\.(?!transparent\b)\w+',
    );
    final allowed = ['lib/app/theme/', 'lib/app/ads/'];
    final offenders = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final path = file.path.replaceAll(r'\', '/');
      if (allowed.any(path.startsWith)) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final code = lines[i].split('//').first;
        if (literal.hasMatch(code)) offenders.add('$path:${i + 1}');
      }
    }
    expect(offenders, isEmpty);
  });
}
