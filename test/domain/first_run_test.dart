import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/first_run.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';

void main() {
  group('InstallRules.resolve (A63, RUN-7)', () {
    const now = 1760281200000;

    test('a fresh database starts the flow and stamps the first launch', () {
      final r = InstallRules.resolve(
        const StoredInstallState(),
        freshDatabase: true,
        nowMillis: now,
      );
      expect(
        r.state,
        const InstallState(firstRunDone: false, firstLaunchAt: now),
      );
      expect(r.writeFirstRunDone, isTrue);
      expect(r.writeFirstLaunchAt, isTrue);
      expect(r.applyRegionDefaults, isTrue);
    });

    test('an existing database without the keys is an upgrade: no flow, '
        'first launch is now, settings untouched', () {
      final r = InstallRules.resolve(
        const StoredInstallState(),
        freshDatabase: false,
        nowMillis: now,
      );
      expect(
        r.state,
        const InstallState(firstRunDone: true, firstLaunchAt: now),
      );
      expect(r.writeFirstRunDone, isTrue);
      expect(r.writeFirstLaunchAt, isTrue);
      expect(r.applyRegionDefaults, isFalse);
    });

    test('stored values win and nothing is rewritten', () {
      for (final done in [true, false]) {
        final r = InstallRules.resolve(
          StoredInstallState(firstRunDone: done, firstLaunchAt: 5),
          freshDatabase: false,
          nowMillis: now,
        );
        expect(r.state, InstallState(firstRunDone: done, firstLaunchAt: 5));
        expect(r.writeFirstRunDone, isFalse);
        expect(r.writeFirstLaunchAt, isFalse);
        expect(r.applyRegionDefaults, isFalse);
      }
    });

    test('a flow left before its end shows again on the next launch', () {
      // First launch wrote `false`; the database is no longer new.
      final r = InstallRules.resolve(
        const StoredInstallState(firstRunDone: false, firstLaunchAt: 5),
        freshDatabase: false,
        nowMillis: now,
      );
      expect(r.state.firstRunDone, isFalse);
      expect(r.applyRegionDefaults, isFalse);
    });
  });

  group('RegionDefaults (RUN-4, proposed)', () {
    test('no region or an unknown one: kg, km, Monday (the app defaults)', () {
      for (final region in [null, '', 'HU', 'DE', 'XX']) {
        final d = RegionDefaults.of(region);
        expect(d.weightUnit, AppSettings.defaults.weightUnit, reason: region);
        expect(d.distanceUnit, AppSettings.defaults.distanceUnit);
        expect(d.weekStart, AppSettings.defaults.weekStart);
      }
      expect(AppSettings.defaults.weightUnit, WeightUnit.kg);
      expect(AppSettings.defaults.distanceUnit, DistanceUnit.km);
      expect(AppSettings.defaults.weekStart, WeekStart.mon);
    });

    test('the United States: lb, mi, Sunday', () {
      expect(
        RegionDefaults.of('US'),
        const RegionDefaults(
          weightUnit: WeightUnit.lb,
          distanceUnit: DistanceUnit.mi,
          weekStart: WeekStart.sun,
        ),
      );
    });

    test('each choice follows its own list', () {
      // The UK: miles, but kg and Monday.
      expect(
        RegionDefaults.of('GB'),
        const RegionDefaults(
          weightUnit: WeightUnit.kg,
          distanceUnit: DistanceUnit.mi,
          weekStart: WeekStart.mon,
        ),
      );
      // Canada and Brazil: Sunday only.
      for (final region in ['CA', 'BR']) {
        expect(
          RegionDefaults.of(region),
          const RegionDefaults(
            weightUnit: WeightUnit.kg,
            distanceUnit: DistanceUnit.km,
            weekStart: WeekStart.sun,
          ),
        );
      }
    });

    test('a Saturday region reads as Monday (D84)', () {
      expect(RegionDefaults.of('EG').weekStart, WeekStart.mon);
    });

    test('lower case region codes work', () {
      expect(RegionDefaults.of('us').weightUnit, WeightUnit.lb);
    });
  });
}
