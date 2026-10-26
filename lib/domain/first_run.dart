import '../core/units.dart';
import 'settings/app_settings.dart';

/// Per-install state of the first-run flow (DATA_MODEL "Sprint 4"): keys
/// in the settings table outside `AppSettings`, so never in a backup.
final class InstallState {
  const InstallState({required this.firstRunDone, required this.firstLaunchAt});

  /// The flow ended or was skipped (RUN-7).
  final bool firstRunDone;

  /// UTC epoch milliseconds of the first launch of a build with this key.
  final int firstLaunchAt;

  @override
  bool operator ==(Object other) =>
      other is InstallState &&
      other.firstRunDone == firstRunDone &&
      other.firstLaunchAt == firstLaunchAt;

  @override
  int get hashCode => Object.hash(firstRunDone, firstLaunchAt);

  @override
  String toString() =>
      'InstallState(firstRunDone: $firstRunDone, firstLaunchAt: '
      '$firstLaunchAt)';
}

/// The stored keys as read; `null` when a key is missing or unreadable.
final class StoredInstallState {
  const StoredInstallState({this.firstRunDone, this.firstLaunchAt});

  final bool? firstRunDone;
  final int? firstLaunchAt;
}

/// What a launch does with the stored keys.
typedef InstallResolution = ({
  InstallState state,
  bool writeFirstRunDone,
  bool writeFirstLaunchAt,

  /// Write the region's units and week start (RUN-4): only on the first
  /// launch of a fresh install, so Settings, the Units step and a skip
  /// from Welcome all start from them.
  bool applyRegionDefaults,
});

abstract final class InstallRules {
  /// A missing `firstRunDone` is `false` when the database was created by
  /// this launch (a fresh install) and `true` otherwise (an upgrade: users
  /// of earlier builds never see the flow, A63). A missing
  /// `firstLaunchAt` is now. Both are written once, so a flow left before
  /// its end shows again on the next launch.
  static InstallResolution resolve(
    StoredInstallState stored, {
    required bool freshDatabase,
    required int nowMillis,
  }) {
    final done = stored.firstRunDone;
    final launch = stored.firstLaunchAt;
    return (
      state: InstallState(
        firstRunDone: done ?? !freshDatabase,
        firstLaunchAt: launch ?? nowMillis,
      ),
      writeFirstRunDone: done == null,
      writeFirstLaunchAt: launch == null,
      applyRegionDefaults: done == null && freshDatabase,
    );
  }
}

/// The units and week start a region uses (RUN-4, PROPOSED): lb, mi and
/// Sunday where they are customary, else the app defaults (kg, km,
/// Monday). Regions whose week starts on Saturday get Monday (D84).
final class RegionDefaults {
  const RegionDefaults({
    required this.weightUnit,
    required this.distanceUnit,
    required this.weekStart,
  });

  /// [region] is an ISO 3166 country code (`US`), from the phone's locale.
  factory RegionDefaults.of(String? region) {
    final r = region?.toUpperCase() ?? '';
    const d = AppSettings.defaults;
    return RegionDefaults(
      weightUnit: _pounds.contains(r) ? WeightUnit.lb : d.weightUnit,
      distanceUnit: _miles.contains(r) ? DistanceUnit.mi : d.distanceUnit,
      weekStart: _sunday.contains(r) ? WeekStart.sun : d.weekStart,
    );
  }

  final WeightUnit weightUnit;
  final DistanceUnit distanceUnit;
  final WeekStart weekStart;

  /// Countries that weigh in pounds.
  static const _pounds = {'US', 'LR', 'MM'};

  /// Countries whose road distances are in miles.
  static const _miles = {'US', 'GB', 'LR', 'MM'};

  /// CLDR week data, first day Sunday.
  static const _sunday = {
    'AG', 'AS', 'BD', 'BR', 'BS', 'BT', 'BW', 'BZ', 'CA', 'CO', 'DM', //
    'DO', 'ET', 'GT', 'GU', 'HK', 'HN', 'ID', 'IL', 'IN', 'JM', 'JP',
    'KE', 'KH', 'KR', 'LA', 'MH', 'MM', 'MO', 'MT', 'MX', 'MZ', 'NI',
    'NP', 'PA', 'PE', 'PH', 'PK', 'PR', 'PT', 'PY', 'SA', 'SG', 'SV',
    'TH', 'TT', 'TW', 'UM', 'US', 'VE', 'VI', 'WS', 'YE', 'ZA', 'ZW',
  };

  @override
  bool operator ==(Object other) =>
      other is RegionDefaults &&
      other.weightUnit == weightUnit &&
      other.distanceUnit == distanceUnit &&
      other.weekStart == weekStart;

  @override
  int get hashCode => Object.hash(weightUnit, distanceUnit, weekStart);

  @override
  String toString() => 'RegionDefaults($weightUnit, $distanceUnit, $weekStart)';
}
