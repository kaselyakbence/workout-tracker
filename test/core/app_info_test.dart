import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/app_info.dart';

void main() {
  final line = File(
    'pubspec.yaml',
  ).readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
  final parts = line.split(':').last.trim().split('+');

  test('AppInfo.version matches pubspec.yaml (written into backups)', () {
    expect(parts.first, AppInfo.version);
  });

  test('AppInfo.build matches the build number in pubspec.yaml', () {
    expect(int.parse(parts.last), AppInfo.build);
  });

  test('the privacy policy URL is https (PRIV-2)', () {
    expect(Uri.parse(AppInfo.privacyPolicyUrl).scheme, 'https');
  });

  test('the Legal notice row ships off (PRIV-3)', () {
    expect(AppInfo.showLegalNotice, isFalse);
  });
}
