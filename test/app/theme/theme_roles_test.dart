import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';

/// THEME-3: colours come from the palette roles only.
void main() {
  test('the tokens carry the roles of palettes.json, in order', () {
    final json =
        jsonDecode(File('docs/sprint6/palettes.json').readAsStringSync())
            as Map<String, dynamic>;
    final themes = json['themes'] as Map<String, dynamic>;
    final cobalt = themes['cobalt'] as Map<String, dynamic>;
    final cobaltDark = cobalt['dark'] as Map<String, dynamic>;
    for (final tokens in [AppTokens.dark, AppTokens.light]) {
      expect(tokens.roles.keys.toList(), cobaltDark.keys.toList());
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
