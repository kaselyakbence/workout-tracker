/// What a typed-time pop-up sets (POP-3 to POP-5); it picks the limits.
enum TypedTimeKind {
  /// A rest time (POP-4): 0:00 (no rest) to 59:59.
  rest(maxMinutes: 59, minuteDigits: 2),

  /// A timed exercise's goal (POP-3, Y4): 0:00 (no target) to 59:59.
  goal(maxMinutes: 59, minuteDigits: 2),

  /// A cardio duration (POP-5): minutes can go above 59, up to 999.
  duration(maxMinutes: 999, minuteDigits: 3);

  const TypedTimeKind({required this.maxMinutes, required this.minuteDigits});

  final int maxMinutes;

  /// How many digits the min field takes.
  final int minuteDigits;

  /// The largest value (POP-2, PROPOSED, A99): 59:59, or 999:59.
  int get maxSeconds => maxMinutes * 60 + 59;
}

/// The typed-time pop-up's arithmetic (POP-2), pure.
abstract final class TypedTime {
  /// The sec field takes two digits.
  static const secondDigits = 2;

  /// The fields' starting text for [seconds]: minutes as is, seconds as two
  /// digits (boards 137, 151 to 154: "1" and "45").
  static ({String minutes, String seconds}) fields(int seconds) => (
    minutes: '${seconds ~/ 60}',
    seconds: (seconds % 60).toString().padLeft(2, '0'),
  );

  /// The time the fields say, in seconds: whole numbers, an empty field
  /// counts as 0, seconds above 59 carry into the minutes, and the result
  /// stops at [TypedTimeKind.maxSeconds].
  static int seconds(String minutes, String seconds, TypedTimeKind kind) {
    final total = _whole(minutes) * 60 + _whole(seconds);
    return total > kind.maxSeconds ? kind.maxSeconds : total;
  }

  static int _whole(String text) {
    final t = text.trim();
    return t.isEmpty ? 0 : (int.tryParse(t) ?? 0).clamp(0, 1 << 30);
  }
}
