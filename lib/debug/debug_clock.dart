import '../core/clock.dart';

/// **Debug only.** A clock that starts at a fixed local time and then
/// advances with real elapsed time, so screenshots always see the same
/// "now" while new entries still get increasing timestamps.
final class DebugClock implements Clock {
  DebugClock(this.start) : _elapsed = Stopwatch()..start();

  final DateTime start;
  final Stopwatch _elapsed;

  @override
  DateTime now() => start.add(_elapsed.elapsed);
}

/// **Debug only.** A clock the seeder moves to each record's time, so
/// `createdAt` / `finishedAt` match the sample data.
final class SettableClock implements Clock {
  SettableClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void set(DateTime value) => _now = value;
}
