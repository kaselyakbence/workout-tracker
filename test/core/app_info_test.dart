import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/app_info.dart';

void main() {
  test('AppInfo.version matches pubspec.yaml (written into backups)', () {
    final line = File(
      'pubspec.yaml',
    ).readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.split(':').last.trim().split('+').first, AppInfo.version);
  });
}
