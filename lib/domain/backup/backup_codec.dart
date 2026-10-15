import 'dart:convert';

import '../../core/time.dart';
import '../../core/units.dart';
import '../draft_policy.dart';
import '../models/models.dart';
import '../settings/app_settings.dart';
import '../settings/theme_preference.dart';
import '../validation/names.dart';
import '../validation/number_input.dart';
import '../validation/set_rules.dart';
import 'iso_time.dart';

/// A finished entry as it travels in a backup: its own fields plus the
/// sets (strength) or intervals (cardio, version 2) in position order
/// (EXPORT_FORMAT "entries"). An entry never has both.
final class BackupEntry {
  const BackupEntry({
    required this.id,
    required this.exerciseId,
    required this.performedAt,
    required this.finishedAt,
    required this.notes,
    required this.sets,
    this.intervals = const [],
  });

  final String id;
  final String exerciseId;
  final ZonedInstant performedAt;
  final ZonedInstant finishedAt;
  final String? notes;
  final List<SetData> sets;
  final List<IntervalData> intervals;

  BackupEntry withExercise(String exerciseId) => BackupEntry(
    id: id,
    exerciseId: exerciseId,
    performedAt: performedAt,
    finishedAt: finishedAt,
    notes: notes,
    sets: sets,
    intervals: intervals,
  );
}

/// The contents of a backup file (EXPORT_FORMAT, schema version 2; a
/// version 1 file reads as version 2 with the new fields absent).
final class BackupData {
  const BackupData({
    required this.categories,
    required this.exercises,
    required this.entries,
    required this.bodyMeasurements,
    this.routines = const [],
    this.settings,
    this.exportedAt,
  });

  final List<Category> categories;
  final List<Exercise> exercises;
  final List<BackupEntry> entries;
  final List<BodyMeasurement> bodyMeasurements;

  /// Routines with their exercise ids in order (ROUT-13).
  final List<Routine> routines;

  /// Exported for a future restore; ignored on import in the MVP.
  final AppSettings? settings;
  final ZonedInstant? exportedAt;
}

/// Why a backup file was refused (IO-5, IO-7). Nothing has been written.
sealed class BackupException implements Exception {
  const BackupException();
}

/// Not JSON, or not our `format` ("This is not a Workout Log backup.").
final class NotABackupException extends BackupException {
  const NotABackupException();
}

/// `schemaVersion` newer than this app supports.
final class NewerBackupException extends BackupException {
  const NewerBackupException(this.version);
  final int version;
}

/// Failed validation; [problems] name the field and the rule, in file
/// order (EXPORT_FORMAT import step 3).
final class InvalidBackupException extends BackupException {
  const InvalidBackupException(this.problems);
  final List<String> problems;
}

/// Reads and writes the backup file (EXPORT_FORMAT.md). Pure Dart.
abstract final class BackupCodec {
  static const format = 'workoutlog-backup';

  /// The version this app writes. It reads 1 and 2 (EXPORT_FORMAT v2, D42).
  static const schemaVersion = 2;

  /// Suggested file name (IO-2): `workoutlog-backup-YYYYMMDD-HHmm.json`.
  static String fileName(ZonedInstant at) {
    final w = at.wallClock;
    String two(int v) => v.toString().padLeft(2, '0');
    return 'workoutlog-backup-${w.year}${two(w.month)}${two(w.day)}'
        '-${two(w.hour)}${two(w.minute)}.json';
  }

  // ---- export ----

  /// The file text. Categories and exercises store `createdAt` as UTC ms
  /// only, so they are written with [createdAtOffsetMinutes] (the device's
  /// current offset, D24); entries use their own stored offset.
  static String encode(
    BackupData data, {
    required int createdAtOffsetMinutes,
    required String appName,
    required String appVersion,
  }) {
    String created(int ms) =>
        IsoTime.format(ZonedInstant(ms, createdAtOffsetMinutes));
    final s = data.settings;
    // A cardio entry is written with `intervals`, never `sets`.
    final cardio = {
      for (final x in data.exercises)
        if (x.type == ExerciseType.cardio) x.id,
    };
    final map = <String, Object?>{
      'format': format,
      'schemaVersion': schemaVersion,
      'exportedAt': data.exportedAt == null
          ? null
          : IsoTime.format(data.exportedAt!),
      'app': {'name': appName, 'version': appVersion},
      if (s != null)
        'settings': {
          'theme': s.theme.name,
          'weightUnit': s.weightUnit.name,
          'distanceUnit': s.distanceUnit.name,
          'restSeconds': s.restSeconds,
          'autoStartRestTimer': s.autoStartRestTimer,
          'draftRetentionDays': s.draftRetentionDays,
          'weekStart': s.weekStart.name,
        },
      'categories': [
        for (final c in data.categories)
          {
            'id': c.id,
            'name': c.name,
            'hidden': c.hidden,
            'createdAt': created(c.createdAtMillis),
          },
      ],
      'exercises': [
        for (final x in data.exercises)
          {
            'id': x.id,
            'name': x.name,
            'type': x.type.name,
            'categoryId': x.categoryId,
            'hidden': x.hidden,
            'createdAt': created(x.createdAtMillis),
            'restSeconds': x.restSeconds,
            'weightUnit': x.weightUnit?.name,
            'cardioMetrics': x.cardioMetrics == null
                ? null
                : [for (final m in x.cardioMetrics!) m.name],
          },
      ],
      'entries': [
        for (final e in data.entries)
          {
            'id': e.id,
            'exerciseId': e.exerciseId,
            'performedAt': IsoTime.format(e.performedAt),
            'finishedAt': IsoTime.format(e.finishedAt),
            'notes': e.notes,
            if (cardio.contains(e.exerciseId))
              'intervals': [
                for (final i in e.intervals)
                  {
                    'durationSeconds': i.durationSeconds,
                    'distanceM': _number(i.distanceM),
                    'speedKmh': _number(i.speedKmh),
                    'inclinePercent': _number(i.inclinePercent),
                    'level': _number(i.level),
                    'heartRateBpm': i.heartRateBpm,
                    'caloriesKcal': _number(i.caloriesKcal),
                  },
              ]
            else
              'sets': [
                for (final s in e.sets)
                  {'reps': s.reps, 'weightKg': _number(s.weightKg)},
              ],
          },
      ],
      'bodyMeasurements': [
        for (final m in data.bodyMeasurements)
          {
            'id': m.id,
            'measuredAt': IsoTime.format(m.measuredAt),
            'weightKg': _number(m.weightKg),
            'bodyFatPercent': _number(m.bodyFatPercent),
            'notes': m.notes,
            'values': [
              for (final v in m.values)
                {
                  'kind': v.kind.wire,
                  'name': v.name,
                  'unit': v.unit,
                  'value': _number(v.value),
                },
            ],
          },
      ],
      'routines': [
        for (final r in data.routines)
          {
            'id': r.id,
            'name': r.name,
            'createdAt': created(r.createdAtMillis),
            'exerciseIds': r.exerciseIds,
          },
      ],
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  /// Up to 6 decimals; whole numbers stay integers (EXPORT_FORMAT).
  static num? _number(double? v) {
    if (v == null) return null;
    final rounded = roundHalfUp(v, 6);
    return rounded == rounded.roundToDouble() ? rounded.round() : rounded;
  }

  // ---- import ----

  /// Parses and validates [text] completely (EXPORT_FORMAT steps 1–3).
  /// Throws a [BackupException]; never returns partial data.
  static BackupData decode(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const NotABackupException();
    }
    if (json is! Map<String, Object?> || json['format'] != format) {
      throw const NotABackupException();
    }
    final version = json['schemaVersion'];
    if (version is! int || version < 1) {
      throw const InvalidBackupException(['schemaVersion: must be 1 or more']);
    }
    if (version > schemaVersion) throw NewerBackupException(version);
    final v = _Validator(version);
    final data = v.read(json);
    if (v.problems.isNotEmpty) throw InvalidBackupException(v.problems);
    return data;
  }
}

/// Walks the JSON and collects every problem with its path.
class _Validator {
  _Validator(this.version);

  /// The file's `schemaVersion` (1 or 2). Version 1 has no cardio, no
  /// per-exercise settings and no routines; those fields are ignored.
  final int version;

  bool get _v2 => version >= 2;

  final problems = <String>[];

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{12}$',
  );

  void _fail(String path, String rule) => problems.add('$path: $rule');

  List<Map<String, Object?>> _list(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! List) {
      _fail(key, 'must be a list');
      return const [];
    }
    final result = <Map<String, Object?>>[];
    for (var i = 0; i < value.length; i++) {
      final item = value[i];
      if (item is Map<String, Object?>) {
        result.add(item);
      } else {
        _fail('$key[$i]', 'must be an object');
      }
    }
    return result;
  }

  String _id(Map<String, Object?> o, String path, Set<String> seen) {
    final id = o['id'];
    if (id is! String || !_uuid.hasMatch(id)) {
      _fail('$path.id', 'must be a UUID');
      return '';
    }
    final lower = id.toLowerCase();
    if (!seen.add(lower)) _fail('$path.id', 'is used twice');
    return lower;
  }

  String _name(Map<String, Object?> o, String path, int maxLength) {
    final raw = o['name'];
    if (raw is! String) {
      _fail('$path.name', 'must be text');
      return '';
    }
    if (NameRules.validate(raw, maxLength: maxLength) != null) {
      _fail('$path.name', 'must be 1 to $maxLength characters');
    }
    return NameRules.normalize(raw);
  }

  bool _bool(Map<String, Object?> o, String key, String path) {
    final v = o[key];
    if (v is! bool) _fail('$path.$key', 'must be true or false');
    return v is bool && v;
  }

  ZonedInstant _time(Map<String, Object?> o, String key, String path) {
    final t = IsoTime.parse(o[key]);
    if (t == null) {
      _fail('$path.$key', 'must be a date and time with an offset');
      return const ZonedInstant(0, 0);
    }
    return t;
  }

  String? _optText(Map<String, Object?> o, String key, String path) {
    final v = o[key];
    if (v == null) return null;
    if (v is! String) _fail('$path.$key', 'must be text or null');
    return v is String ? v : null;
  }

  double? _number(
    Object? v,
    String path, {
    bool required = false,
    double min = 0,
    double max = NumberInput.maxValue + 0.0,
    bool minExclusive = false,
  }) {
    if (v == null) {
      if (required) _fail(path, 'is required');
      return null;
    }
    if (v is! num || !v.isFinite) {
      _fail(path, 'must be a number');
      return null;
    }
    final d = v.toDouble();
    if ((minExclusive ? d <= min : d < min) || d > max) {
      _fail(path, 'must be between ${_n(min)} and ${_n(max)}');
    }
    return d;
  }

  static String _n(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  BackupData read(Map<String, Object?> json) {
    final categoryIds = <String>{};
    final categories = <Category>[];
    final cats = _list(json, 'categories');
    for (var i = 0; i < cats.length; i++) {
      final o = cats[i];
      final p = 'categories[$i]';
      categories.add(
        Category(
          id: _id(o, p, categoryIds),
          name: _name(o, p, NameRules.categoryMaxLength),
          hidden: _bool(o, 'hidden', p),
          createdAtMillis: _time(o, 'createdAt', p).utcMillis,
        ),
      );
    }

    final exerciseIds = <String>{};
    final exerciseTypes = <String, ExerciseType>{};
    final exercises = <Exercise>[];
    final exs = _list(json, 'exercises');
    for (var i = 0; i < exs.length; i++) {
      final o = exs[i];
      final p = 'exercises[$i]';
      final id = _id(o, p, exerciseIds);
      final typeName = o['type'];
      final type = ExerciseType.values
          .where((t) => t.name == typeName && (_v2 || t != ExerciseType.cardio))
          .firstOrNull;
      if (type == null) {
        _fail(
          '$p.type',
          _v2
              ? 'must be repsWeight, repsOnly or cardio'
              : 'must be repsWeight or repsOnly',
        );
      }
      final settings = _v2
          ? _exerciseSettings(o, p, type)
          : (rest: null, unit: null, metrics: null);
      final categoryId = o['categoryId'];
      if (categoryId != null &&
          (categoryId is! String ||
              !categoryIds.contains(categoryId.toLowerCase()))) {
        _fail('$p.categoryId', 'must be null or a category in this file');
      }
      exerciseTypes[id] = type ?? ExerciseType.repsWeight;
      exercises.add(
        Exercise(
          id: id,
          name: _name(o, p, NameRules.exerciseMaxLength),
          type: type ?? ExerciseType.repsWeight,
          categoryId: categoryId is String ? categoryId.toLowerCase() : null,
          hidden: _bool(o, 'hidden', p),
          createdAtMillis: _time(o, 'createdAt', p).utcMillis,
          restSeconds: settings.rest,
          weightUnit: settings.unit,
          cardioMetrics: settings.metrics,
        ),
      );
    }

    final entryIds = <String>{};
    final entries = <BackupEntry>[];
    final ens = _list(json, 'entries');
    for (var i = 0; i < ens.length; i++) {
      final o = ens[i];
      final p = 'entries[$i]';
      final id = _id(o, p, entryIds);
      final exerciseId = o['exerciseId'];
      final type = exerciseId is String
          ? exerciseTypes[exerciseId.toLowerCase()]
          : null;
      if (type == null) {
        _fail('$p.exerciseId', 'must be an exercise in this file');
      }
      final setsJson = o['sets'];
      final sets = <SetData>[];
      final intervals = <IntervalData>[];
      if (type == ExerciseType.cardio) {
        // CARD-3: a cardio entry has intervals instead of sets.
        if (setsJson != null) {
          _fail('$p.sets', 'must be absent for a cardio exercise');
        }
        intervals.addAll(_intervals(o['intervals'], '$p.intervals'));
      } else if (o['intervals'] != null) {
        _fail('$p.intervals', 'must be absent for a strength exercise');
      } else if (setsJson is! List || setsJson.isEmpty) {
        _fail('$p.sets', 'must list at least one set');
      } else {
        for (var j = 0; j < setsJson.length; j++) {
          final s = setsJson[j];
          final sp = '$p.sets[$j]';
          if (s is! Map<String, Object?>) {
            _fail(sp, 'must be an object');
            continue;
          }
          final reps = s['reps'];
          if (reps is! int || reps < 1 || reps > NumberInput.maxValue) {
            _fail('$sp.reps', 'must be a whole number from 1 to 9999');
          }
          final weight = _number(
            s['weightKg'],
            '$sp.weightKg',
            max: SetRules.maxWeightKg,
          );
          if (type == ExerciseType.repsOnly && weight != null) {
            _fail('$sp.weightKg', 'must be null for a reps-only exercise');
          }
          if (type == ExerciseType.repsWeight && s['weightKg'] == null) {
            _fail('$sp.weightKg', 'is required for a reps & weight exercise');
          }
          sets.add(SetData(reps: reps is int ? reps : 1, weightKg: weight));
        }
      }
      entries.add(
        BackupEntry(
          id: id,
          exerciseId: exerciseId is String ? exerciseId.toLowerCase() : '',
          performedAt: _time(o, 'performedAt', p),
          finishedAt: _time(o, 'finishedAt', p),
          notes: _optText(o, 'notes', p),
          sets: sets,
          intervals: intervals,
        ),
      );
    }

    final measurementIds = <String>{};
    final measurements = <BodyMeasurement>[];
    final bms = _list(json, 'bodyMeasurements');
    for (var i = 0; i < bms.length; i++) {
      final o = bms[i];
      final p = 'bodyMeasurements[$i]';
      final id = _id(o, p, measurementIds);
      final weight = _number(
        o['weightKg'],
        '$p.weightKg',
        required: true,
        minExclusive: true,
        max: SetRules.maxWeightKg,
      );
      final fat = _number(o['bodyFatPercent'], '$p.bodyFatPercent', max: 100);
      final values = <MeasurementValue>[];
      final vs = o['values'];
      if (vs != null && vs is! List) _fail('$p.values', 'must be a list');
      if (vs is List) {
        for (var j = 0; j < vs.length; j++) {
          final v = vs[j];
          final vp = '$p.values[$j]';
          if (v is! Map<String, Object?>) {
            _fail(vp, 'must be an object');
            continue;
          }
          final kind = MeasurementKind.values
              .where((k) => k.wire == v['kind'])
              .firstOrNull;
          if (kind == null) {
            _fail('$vp.kind', 'is not a known measurement');
            continue;
          }
          final value = _number(
            v['value'],
            '$vp.value',
            required: true,
            max: kind.isPercent ? 100 : NumberInput.maxValue + 0.0,
          );
          final name = _optText(v, 'name', vp)?.trim();
          final unit = _optText(v, 'unit', vp)?.trim();
          if (kind == MeasurementKind.custom &&
              (name == null ||
                  name.isEmpty ||
                  name.runes.length > MeasurementRules.maxCustomNameLength)) {
            _fail('$vp.name', 'a custom measurement needs a name');
          }
          final custom = kind == MeasurementKind.custom;
          values.add(
            MeasurementValue(
              kind: kind,
              value: value ?? 0,
              name: custom ? name : null,
              unit: custom ? unit : null,
            ),
          );
        }
      }
      measurements.add(
        BodyMeasurement(
          id: id,
          measuredAt: _time(o, 'measuredAt', p),
          weightKg: weight ?? 0,
          bodyFatPercent: fat,
          notes: _optText(o, 'notes', p),
          values: values,
        ),
      );
    }

    final routines = _v2 ? _routines(json, exerciseIds) : const <Routine>[];

    return BackupData(
      categories: categories,
      exercises: exercises,
      entries: entries,
      bodyMeasurements: measurements,
      routines: routines,
      exportedAt: IsoTime.parse(json['exportedAt']),
      settings: _settings(json['settings']),
    );
  }

  /// Version 2 exercise fields (EXPORT_FORMAT v2): `restSeconds` (15..600 or
  /// null), `weightUnit` (kg, lb or null), `cardioMetrics` (a list for
  /// cardio, null otherwise). Absent means null. Strength-only fields must
  /// be null for cardio (CARD-14).
  ({int? rest, WeightUnit? unit, List<CardioMetric>? metrics})
  _exerciseSettings(Map<String, Object?> o, String p, ExerciseType? type) {
    final cardio = type == ExerciseType.cardio;
    int? rest;
    final r = o['restSeconds'];
    if (r != null) {
      if (r is! int ||
          r < RestTimerLimits.minSeconds ||
          r > RestTimerLimits.maxSeconds) {
        _fail('$p.restSeconds', 'must be null or 15 to 600 seconds');
      } else if (cardio) {
        _fail('$p.restSeconds', 'must be null for a cardio exercise');
      } else {
        rest = r;
      }
    }
    WeightUnit? unit;
    final u = o['weightUnit'];
    if (u != null) {
      unit = WeightUnit.values.where((w) => w.name == u).firstOrNull;
      if (unit == null) {
        _fail('$p.weightUnit', 'must be null, kg or lb');
      } else if (cardio) {
        _fail('$p.weightUnit', 'must be null for a cardio exercise');
        unit = null;
      }
    }
    List<CardioMetric>? metrics;
    final m = o['cardioMetrics'];
    if (cardio) {
      if (m is! List) {
        _fail('$p.cardioMetrics', 'must be a list for a cardio exercise');
        metrics = const [];
      } else {
        final names = CardioMetric.values.map((c) => c.name).toSet();
        for (final k in m) {
          if (k is! String || !names.contains(k)) {
            _fail('$p.cardioMetrics', 'has an unknown metric: $k');
          }
        }
        metrics = CardioMetric.ordered(m.whereType<String>());
      }
    } else if (m != null) {
      _fail('$p.cardioMetrics', 'must be null for a strength exercise');
    }
    return (rest: rest, unit: unit, metrics: metrics);
  }

  /// A cardio entry's intervals (CARD-3): at least one; duration required
  /// (1 s to 24 h); metric values optional, within sanity limits.
  List<IntervalData> _intervals(Object? json, String p) {
    if (json is! List || json.isEmpty) {
      _fail(p, 'must list at least one interval');
      return const [];
    }
    final out = <IntervalData>[];
    for (var j = 0; j < json.length; j++) {
      final i = json[j];
      final ip = '$p[$j]';
      if (i is! Map<String, Object?>) {
        _fail(ip, 'must be an object');
        continue;
      }
      final d = i['durationSeconds'];
      if (d is! int || d < 1 || d > _maxIntervalSeconds) {
        _fail('$ip.durationSeconds', 'must be a whole number from 1 to 86400');
      }
      int? wholeOrNull(String key, int max) {
        final v = i[key];
        if (v == null) return null;
        if (v is! int || v < 0 || v > max) {
          _fail('$ip.$key', 'must be null or a whole number from 0 to $max');
          return null;
        }
        return v;
      }

      out.add(
        IntervalData(
          durationSeconds: d is int ? d : 1,
          distanceM: _number(i['distanceM'], '$ip.distanceM', max: 1000000),
          speedKmh: _number(i['speedKmh'], '$ip.speedKmh'),
          inclinePercent: _number(
            i['inclinePercent'],
            '$ip.inclinePercent',
            min: -100,
            max: 100,
          ),
          level: _number(i['level'], '$ip.level'),
          heartRateBpm: wholeOrNull('heartRateBpm', NumberInput.maxValue),
          caloriesKcal: _number(
            i['caloriesKcal'],
            '$ip.caloriesKcal',
            max: 99999,
          ),
        ),
      );
    }
    return out;
  }

  static const _maxIntervalSeconds = 24 * 60 * 60;

  /// Routines (ROUT-13, version 2): never missing; names 1 to 40
  /// characters; at least one exercise of this file, none twice.
  List<Routine> _routines(Map<String, Object?> json, Set<String> exerciseIds) {
    final ids = <String>{};
    final out = <Routine>[];
    final list = _list(json, 'routines');
    for (var i = 0; i < list.length; i++) {
      final o = list[i];
      final p = 'routines[$i]';
      final id = _id(o, p, ids);
      final raw = o['exerciseIds'];
      final exercises = <String>[];
      if (raw is! List || raw.isEmpty) {
        _fail('$p.exerciseIds', 'must list at least one exercise');
      } else {
        for (final x in raw) {
          final key = x is String ? x.toLowerCase() : null;
          if (key == null || !exerciseIds.contains(key)) {
            _fail('$p.exerciseIds', 'must only name exercises in this file');
          } else if (exercises.contains(key)) {
            _fail('$p.exerciseIds', 'must not name an exercise twice');
          } else {
            exercises.add(key);
          }
        }
      }
      out.add(
        Routine(
          id: id,
          name: _name(o, p, NameRules.routineMaxLength),
          createdAtMillis: _time(o, 'createdAt', p).utcMillis,
          exerciseIds: exercises,
        ),
      );
    }
    return out;
  }

  /// Read leniently: settings are informational on import (EXPORT_FORMAT).
  static AppSettings? _settings(Object? s) {
    if (s is! Map<String, Object?>) return null;
    T pick<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    return AppSettings(
      theme: pick(
        ThemePreference.values,
        s['theme'],
        ThemePreference.defaultValue,
      ),
      weightUnit: pick(
        WeightUnit.values,
        s['weightUnit'],
        WeightUnit.defaultValue,
      ),
      restSeconds: s['restSeconds'] is int
          ? s['restSeconds']! as int
          : RestTimerLimits.defaultSeconds,
      draftRetentionDays: s['draftRetentionDays'] is int
          ? s['draftRetentionDays']! as int
          : DraftPolicy.defaultRetentionDays,
      weekStart: pick(WeekStart.values, s['weekStart'], WeekStart.defaultValue),
      distanceUnit: pick(
        DistanceUnit.values,
        s['distanceUnit'],
        DistanceUnit.defaultValue,
      ),
      autoStartRestTimer: s['autoStartRestTimer'] is bool
          ? s['autoStartRestTimer']! as bool
          : true,
    );
  }
}
