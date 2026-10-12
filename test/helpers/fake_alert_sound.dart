import 'package:workoutlog/app/services/alert_sound.dart';

/// Counts plays instead of making a sound.
class FakeAlertSound implements AlertSound {
  int plays = 0;

  @override
  Future<void> play() async => plays++;
}
