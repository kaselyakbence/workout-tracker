/// Source of "now" for the whole app (PRODUCT_SPEC TIME-6).
///
/// Nothing outside [SystemClock] may call `DateTime.now()`. Tests inject a
/// fixed or adjustable clock instead.
abstract interface class Clock {
  /// The current instant, in the device's local zone.
  DateTime now();
}

/// The production clock, backed by the device's system time.
final class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}
