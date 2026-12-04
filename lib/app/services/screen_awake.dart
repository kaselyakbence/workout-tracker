import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps the screen on while the stopwatch is open (TIME-6 (sprint 8)).
/// A window flag: no permission, no package.
abstract interface class ScreenAwake {
  Future<void> keepOn(bool on);
}

/// Android: `MainActivity`'s `workouttracker/system` channel.
class PlatformScreenAwake implements ScreenAwake {
  const PlatformScreenAwake();

  static const _channel = MethodChannel('workouttracker/system');

  @override
  Future<void> keepOn(bool on) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('keepScreenOn', on);
    } on PlatformException {
      // The screen just follows the system timeout.
    }
  }
}

final screenAwakeProvider = Provider<ScreenAwake>(
  (ref) => const PlatformScreenAwake(),
);
