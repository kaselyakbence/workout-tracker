import '../routes.dart';

/// ADS-12: the one placement list for the banner (screen 77). Every
/// screen shows it except the ones in [hidden]; dropping a screen later is
/// one line here.
abstract final class BannerPlacement {
  /// The first-run flow (Welcome, Units, Start, preset packs in first
  /// run). The full-screen sample ad joins this list with the Support flow
  /// (V7, SUP-2).
  static const hidden = {
    Routes.firstRun,
    Routes.firstRunUnits,
    Routes.firstRunStart,
    Routes.firstRunPresets,
  };

  /// [path] is the current location's path, without its query.
  static bool showsBanner(String path) => !hidden.contains(path);
}
