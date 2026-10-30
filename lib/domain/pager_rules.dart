/// The main pager's indicator rules (FIX-37, NAV-22, NAV-23).
abstract final class PagerRules {
  /// The one page the page bar lights and the title names at pager
  /// [position] (pages 0 to [count] - 1): the page with the larger visible
  /// share. It switches at the halfway point between two pages, so exactly
  /// one segment is lit and none is half-lit (FIX-37a, FIX-37b).
  static int litPage(double position, int count) {
    if (count <= 0) return 0;
    if (position.isNaN) return 0;
    return position.clamp(0, count - 1).toDouble().round();
  }
}
