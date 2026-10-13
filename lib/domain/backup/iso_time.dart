import '../../core/time.dart';

/// ISO 8601 instants with a numeric offset (EXPORT_FORMAT, TIME-1/2):
/// `2026-10-12T09:56:00+02:00`. Milliseconds are written only when non-zero
/// (`…T09:56:00.250+02:00`), so stored values round-trip exactly.
abstract final class IsoTime {
  static String format(ZonedInstant at) {
    final w = at.wallClock;
    String two(int v) => v.toString().padLeft(2, '0');
    final ms = w.millisecond;
    final fraction = ms == 0 ? '' : '.${ms.toString().padLeft(3, '0')}';
    final off = at.offsetMinutes;
    final sign = off < 0 ? '-' : '+';
    final abs = off.abs();
    return '${w.year.toString().padLeft(4, '0')}-${two(w.month)}-${two(w.day)}'
        'T${two(w.hour)}:${two(w.minute)}:${two(w.second)}$fraction'
        '$sign${two(abs ~/ 60)}:${two(abs % 60)}';
  }

  static final _pattern = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,6}))?)?'
    r'(Z|([+-])(\d{2}):?(\d{2}))$',
  );

  /// Parses an instant with an offset (`Z` means +00:00); `null` when the
  /// text is not one (a missing offset is an error: the offset is data).
  static ZonedInstant? parse(Object? text) {
    if (text is! String) return null;
    final m = _pattern.firstMatch(text);
    if (m == null) return null;
    int g(int i) => int.parse(m.group(i)!);
    final (y, mo, d, h, mi) = (g(1), g(2), g(3), g(4), g(5));
    final s = m.group(6) == null ? 0 : g(6);
    final fraction = m.group(7);
    final ms = fraction == null
        ? 0
        : int.parse(fraction.padRight(3, '0').substring(0, 3));
    if (mo < 1 || mo > 12 || d < 1 || d > 31 || h > 23 || mi > 59 || s > 59) {
      return null;
    }
    final offset = m.group(8) == 'Z'
        ? 0
        : (m.group(9) == '-' ? -1 : 1) * (g(10) * 60 + g(11));
    final wall = DateTime.utc(y, mo, d, h, mi, s, ms);
    if (wall.day != d || wall.month != mo) return null; // 31 Feb etc.
    return ZonedInstant(
      wall.millisecondsSinceEpoch - offset * Duration.millisecondsPerMinute,
      offset,
    );
  }
}
