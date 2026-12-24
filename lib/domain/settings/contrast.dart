import 'dart:math' as math;

/// Pure WCAG contrast rules on 0xAARRGGBB colours (THEME-5, THEME-15).
/// Alpha is ignored: the palettes are opaque.
abstract final class ContrastRules {
  /// The target for marks and lines on their background (THEME-15).
  static const markTarget = 3.0;

  /// The target for small text (THEME-5).
  static const textTarget = 4.5;

  /// The WCAG 2 contrast ratio between [a] and [b], 1 to 21.
  static double ratio(int a, int b) {
    final la = _luminance(a);
    final lb = _luminance(b);
    final hi = math.max(la, lb);
    final lo = math.min(la, lb);
    return (hi + 0.05) / (lo + 0.05);
  }

  /// Whether marks, lines and outlines on [bg] use [primary] (THEME-15):
  /// only when it has 3:1 there; otherwise they use `primaryText` and
  /// `primary` is a fill only (Neon light).
  static bool markUsesPrimary(int primary, int bg) =>
      ratio(primary, bg) >= markTarget;

  static double _luminance(int argb) {
    double channel(int shift) {
      final c = ((argb >> shift) & 0xFF) / 255;
      return c <= 0.04045
          ? c / 12.92
          : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
  }
}
