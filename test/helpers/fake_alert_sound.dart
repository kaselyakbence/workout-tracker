import 'package:workoutlog/app/services/alert_sound.dart';

/// Counts plays instead of making a sound.
class FakeAlertSound implements AlertSound {
  int plays = 0;

  @override
  Future<void> play() async => plays++;

  /// The stopwatch's short beeps before the start and the goal (TIME-7,
  /// TIME-17).
  int beeps = 0;

  @override
  Future<void> beep() async => beeps++;

  /// The longer beep at a hold's start (TIME-17).
  int startBeeps = 0;

  @override
  Future<void> startBeep() async => startBeeps++;
}
