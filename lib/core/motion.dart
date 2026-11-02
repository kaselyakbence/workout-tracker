/// Animation durations (ANIM-10, DESIGN_TOKENS "Motion"). Every timing is
/// defined here once; phase W6 adds the rest of the set.
abstract final class AppMotion {
  /// The three standard durations.
  static const short = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 220);
  static const long = Duration(milliseconds: 300);

  /// A theme or mode change cross-fades the colours (ANIM-5, THEME-6).
  static const themeChange = standard;

  /// [duration], or none when the phone asks for reduced motion (the
  /// system "remove animations" setting, ANIM-10).
  static Duration orNone(Duration duration, {required bool reduced}) =>
      reduced ? Duration.zero : duration;
}
