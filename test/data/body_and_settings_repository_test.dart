import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/repositories/drift_settings_repository.dart';
import 'package:workoutlog/domain/errors.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/settings/appearance.dart';

import '../helpers/test_db.dart';

void main() {
  late TestRepos r;

  setUp(() => r = TestRepos());

  group('body measurements (BODY-2..4)', () {
    BodyMeasurementInput input(
      int day, {
      double weight = 63.5,
      double? fat,
      List<MeasurementValue> values = const [],
    }) => BodyMeasurementInput(
      measuredAt: at(2026, 10, day, 8, 0, 120),
      weightKg: weight,
      bodyFatPercent: fat,
      notes: ' ',
      values: values,
    );

    test('add with extras and read back', () async {
      final m = await r.body.add(
        input(
          1,
          fat: 11,
          values: const [
            MeasurementValue(kind: MeasurementKind.waistCm, value: 80),
            MeasurementValue(
              kind: MeasurementKind.custom,
              value: 35,
              name: ' Arm ',
              unit: 'cm',
            ),
          ],
        ),
      );
      expect(m.weightKg, 63.5);
      expect(m.bodyFatPercent, 11);
      expect(m.notes, isNull);
      expect(m.measuredAt, at(2026, 10, 1, 8, 0, 120));
      expect(m.values.map((v) => v.kind), [
        MeasurementKind.waistCm,
        MeasurementKind.custom,
      ]);
      expect(m.values.last.name, 'Arm');
    });

    test('newest first and latest', () async {
      await r.body.add(input(1, weight: 64));
      await r.body.add(input(3, weight: 63));
      await r.body.add(input(2, weight: 63.5));
      final all = await r.body.watchAll().first;
      expect([for (final m in all) m.weightKg], [63, 63.5, 64]);
      expect((await r.body.latest())!.weightKg, 63);
    });

    test('update replaces values; delete cascades', () async {
      final m = await r.body.add(
        input(
          1,
          values: const [
            MeasurementValue(kind: MeasurementKind.chestCm, value: 95),
          ],
        ),
      );
      await r.body.update(m.id, input(1, weight: 62, fat: 12));
      final u = (await r.body.byId(m.id))!;
      expect(u.weightKg, 62);
      expect(u.values, isEmpty);
      await r.body.delete(m.id);
      expect(await r.db.select(r.db.bodyMeasurementValues).get(), isEmpty);
      expect(await r.body.latest(), isNull);
    });

    test('validation', () async {
      Future<void> bad(BodyMeasurementInput i) => expectLater(
        r.body.add(i),
        throwsA(isA<InvalidMeasurementException>()),
      );
      await bad(input(1, weight: 0));
      await bad(input(1, fat: 101));
      await bad(
        input(
          1,
          values: const [
            MeasurementValue(kind: MeasurementKind.waterPercent, value: 120),
          ],
        ),
      );
      await bad(
        input(
          1,
          values: const [
            MeasurementValue(kind: MeasurementKind.custom, value: 1, name: ' '),
          ],
        ),
      );
      expect(await r.body.watchAll().first, isEmpty);
    });
  });

  group('settings (section 13)', () {
    test('defaults: System, Cobalt, kg, 1:45, 3 days, Monday', () async {
      final s = await r.settings.load();
      expect(s, AppSettings.defaults);
      expect(s.mode, ModeSetting.system);
      expect(s.themeId, ThemeId.cobalt);
      expect(s.weightUnit, WeightUnit.kg);
      expect(s.restSeconds, 105);
      expect(s.draftRetentionDays, 3);
      expect(s.weekStart, WeekStart.mon);
    });

    test('each setting persists', () async {
      await r.settings.setMode(ModeSetting.light);
      await r.settings.setThemeId(ThemeId.forest);
      await r.settings.setWeightUnit(WeightUnit.lb);
      await r.settings.setRestSeconds(90);
      await r.settings.setDraftRetentionDays(7);
      await r.settings.setWeekStart(WeekStart.sun);
      expect(
        await r.settings.load(),
        const AppSettings(
          mode: ModeSetting.light,
          themeId: ThemeId.forest,
          weightUnit: WeightUnit.lb,
          restSeconds: 90,
          draftRetentionDays: 7,
          weekStart: WeekStart.sun,
        ),
      );
    });

    test('values are clamped and snapped', () async {
      await r.settings.setRestSeconds(5);
      expect((await r.settings.load()).restSeconds, 15);
      await r.settings.setRestSeconds(1000);
      expect((await r.settings.load()).restSeconds, 600);
      await r.settings.setRestSeconds(100);
      expect((await r.settings.load()).restSeconds, 105);
      await r.settings.setDraftRetentionDays(0);
      expect((await r.settings.load()).draftRetentionDays, 1);
      await r.settings.setDraftRetentionDays(99);
      expect((await r.settings.load()).draftRetentionDays, 14);
    });

    test('garbage stored values fall back to defaults', () async {
      await r.db.customStatement(
        'INSERT INTO settings (key, value) VALUES '
        "('theme', 'purple'), ('weightUnit', ''), ('restSeconds', 'x')",
      );
      expect(await r.settings.load(), AppSettings.defaults);
    });

    test(
      'sprint 2 keys: auto-start (SET-9) and distance unit (CARD-4)',
      () async {
        final d = await r.settings.load();
        expect(d.autoStartRestTimer, isTrue);
        expect(d.distanceUnit, DistanceUnit.km);
        await r.settings.setAutoStartRestTimer(false);
        await r.settings.setDistanceUnit(DistanceUnit.mi);
        final s = await r.settings.load();
        expect(s.autoStartRestTimer, isFalse);
        expect(s.distanceUnit, DistanceUnit.mi);
        // Unchanged otherwise.
        expect(
          s.copyWith(autoStartRestTimer: true, distanceUnit: DistanceUnit.km),
          AppSettings.defaults,
        );
      },
    );

    test('sprint 2 keys: garbage falls back to the defaults', () async {
      await r.db.customStatement(
        'INSERT INTO settings (key, value) VALUES '
        "('autoStartRestTimer', 'maybe'), ('distanceUnit', 'furlong')",
      );
      expect(await r.settings.load(), AppSettings.defaults);
    });

    test('watch emits changes', () async {
      final units = r.settings.watch().map((s) => s.weightUnit);
      final expectation = expectLater(
        units,
        emitsInOrder([WeightUnit.kg, WeightUnit.lb]),
      );
      await Future<void>.delayed(Duration.zero);
      await r.settings.setWeightUnit(WeightUnit.lb);
      await expectation;
    });

    test('survive closing and reopening the database file', () async {
      final dir = await Directory.systemTemp.createTemp('wt_settings');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/db.sqlite');

      var db = AppDatabase(NativeDatabase(file));
      await DriftSettingsRepository(db).setWeightUnit(WeightUnit.lb);
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);
      expect(
        (await DriftSettingsRepository(db).load()).weightUnit,
        WeightUnit.lb,
      );
    });
  });
}
