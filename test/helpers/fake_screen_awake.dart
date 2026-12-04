import 'package:workoutlog/app/services/screen_awake.dart';

/// Records the keep-screen-on calls (TIME-6).
class FakeScreenAwake implements ScreenAwake {
  final calls = <bool>[];

  /// Whether the screen is kept on now.
  bool get on => calls.isNotEmpty && calls.last;

  @override
  Future<void> keepOn(bool on) async => calls.add(on);
}
