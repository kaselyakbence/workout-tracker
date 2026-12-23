import 'dart:convert';

import '../../core/time.dart';
import '../../core/units.dart';
import '../draft_policy.dart';
import '../errors.dart';
import '../models/models.dart';
import '../rating.dart';
import '../settings/app_settings.dart';
import '../settings/appearance.dart';
import '../validation/cardio_rules.dart';
import '../validation/exercise_rules.dart';
import '../validation/names.dart';
import '../validation/number_input.dart';
import '../validation/set_rules.dart';
import 'iso_time.dart';

/// A finished entry as it travels in a backup: its own fields plus the
/// sets (strength, in position order) or, for a cardio activity (version
/// 3), the duration and values (EXPORT_FORMAT "entries"). Never both.
final class BackupEntry {
  const BackupEntry({
    required this.id,
    required this.exerciseId,
    required this.performedAt,
    required this.finishedAt,
    required this.notes,
    required this.sets,
    this.durationSeconds,
    this.values = const {},
    this.runId,
    this.intervals = const [],
    this.supersetKey,
  });

  final String id;
  final String exerciseId;
  final ZonedInstant performedAt;
  final ZonedInstant finishedAt;
  final String? notes;
  final List<SetData> sets;

  /// Cardio only: at least 1 s.
  final int? durationSeconds;

  /// Cardio only: field id to value (fields without a value are absent).
  /// With [intervals], the whole-session values (INT-5).
  final Map<String, double> values;

  /// Cardio only (version 6, INT-1): the session's intervals in order;
  /// empty for a session saved before them (INT-12).
  final List<CardioInterval> intervals;

  /// The routine run the session belongs to (version 4, HOME-1 (sprint 8));
  /// `null` = none.
  final String? runId;

  /// Shared by the sessions of one superset (version 7, SSET-8); `null` =
  /// none.
  final String? supersetKey;

  bool get isCardio => durationSeconds != null;

  /// The entry moved to [exerciseId], with value keys mapped through
  /// [fieldIds] (a merged activity's fields, EXPORT_FORMAT import step 5).
  BackupEntry withExercise(
    String exerciseId, {
    Map<String, String> fieldIds = const {},
  }) => BackupEntry(
    id: id,
    exerciseId: exerciseId,
    performedAt: performedAt,
    finishedAt: finishedAt,
    notes: notes,
    sets: sets,
    durationSeconds: durationSeconds,
    values: {for (final v in values.entries) fieldIds[v.key] ?? v.key: v.value},
    runId: runId,
    supersetKey: supersetKey,
    intervals: [
      for (final i in intervals)
        CardioInterval(
          durationSeconds: i.durationSeconds,
          values: {
            for (final v in i.values.entries) fieldIds[v.key] ?? v.key: v.value,
          },
        ),
    ],
  );
}

/// The contents of a backup file (EXPORT_FORMAT, schema version 3; version
/// 1 and 2 files read as version 3 with the new fields absent).
final class BackupData {
  const BackupData({
    required this.categories,
    required this.exercises,
    required this.entries,
    required this.bodyMeasurements,
    this.routines = const [],
    this.cardioFields = const [],
    this.routineCompletions = const [],
    this.settings,
    this.exportedAt,
  });

  final List<Category> categories;
  final List<Exercise> exercises;
  final List<BackupEntry> entries;
  final List<BodyMeasurement> bodyMeasurements;

  /// Routines with their exercise ids in order (ROUT-13).
  final List<Routine> routines;

  /// The cardio activities' fields, hidden included (version 3, CARDIO-15).
  final List<CardioField> cardioFields;

  /// Version 3 (ROUT-16).
  final List<RoutineCompletion> routineCompletions;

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

  /// The version this app writes. It reads 1 to 8 (EXPORT_FORMAT v4,
  /// sprint 8: the run link and the wider rest time; v5, sprint 8 Y4:
  /// Count, Use weight, the time goal and time sets; v6, Y6: cardio
  /// intervals and a custom field's scope; v7, Y7: superset links and keys;
  /// v8, sprint 9 Z1: the rating and note of a routine completion).
  static const schemaVersion = 8;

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
    final fieldsByExercise = <String, List<CardioField>>{};
    for (final f in data.cardioFields) {
      (fieldsByExercise[f.exerciseId] ??= []).add(f);
    }
    final ordered = {
      for (final e in fieldsByExercise.entries)
        e.key: CardioFieldOrder.sorted(e.value),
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
          // The Mode under the old name (Q62): informational, never read
          // back; the theme id stays out of the file (THEME-8).
          'theme': s.mode.name,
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
            'useWeight': x.useWeight,
            'timeGoalSeconds': x.timeGoalSeconds,
            'cardioFields': [
              for (final f in ordered[x.id] ?? const <CardioField>[])
                {
                  'id': f.id,
                  'kind': f.kind.name,
                  'presetKey': f.preset?.name,
                  'name': f.name,
                  'unit': f.unit,
                  'step': _number(f.step),
                  'position': f.position,
                  'hidden': f.hidden,
                  'scope': f.isCustom ? f.scope.name : null,
                },
            ],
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
            'runId': e.runId,
            'supersetKey': e.supersetKey,
            if (e.isCardio) ...{
              'durationSeconds': e.durationSeconds,
              // In the activity's field order, so files diff cleanly.
              'values': [
                for (final f in ordered[e.exerciseId] ?? const <CardioField>[])
                  if (e.values[f.id] != null)
                    {'fieldId': f.id, 'value': _number(e.values[f.id])},
              ],
              'cardioIntervals': [
                for (final i in e.intervals)
                  {
                    'durationSeconds': i.durationSeconds,
                    'values': [
                      for (final f
                          in ordered[e.exerciseId] ?? const <CardioField>[])
                        if (i.values[f.id] != null)
                          {'fieldId': f.id, 'value': _number(i.values[f.id])},
                    ],
                  },
              ],
            } else
              'sets': [
                for (final s in e.sets)
                  if (s.durationSeconds case final d?)
                    {'durationSeconds': d, 'weightKg': _number(s.weightKg)}
                  else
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
            // In routine order (SSET-1): the exercises linked with the
            // next one.
            'linkedWithNext': [
              for (final id in r.exerciseIds)
                if (r.linkedNext.contains(id)) id,
            ],
          },
      ],
      'routineCompletions': [
        for (final c in data.routineCompletions)
          {
            'id': c.id,
            'routineId': c.routineId,
            'routineName': c.routineName,
            // Only the finish time has a stored offset; the start uses it.
            'startedAt': IsoTime.format(
              ZonedInstant(c.startedAtMillis, c.finishedAt.offsetMinutes),
            ),
            'finishedAt': IsoTime.format(c.finishedAt),
            'runId': c.runId,
            // BKP-8: null is unrated, never 0.
            'rating': c.rating,
            'note': c.note,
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

  /// The file's `schemaVersion` (1 to 8). Version 1 has no per-exercise
  /// settings and no routines; from version 3 there are cardio activities,
  /// their fields and routine completions; version 4 adds the run link
  /// (`runId` on entries and completions) and rest times 0 to 3599 s;
  /// version 5 the type `timed`, `useWeight`, `timeGoalSeconds` and time
  /// sets (`durationSeconds` in the place of `reps`); version 6 cardio
  /// intervals and field scopes; version 7 superset links on routines
  /// (`linkedWithNext`) and `supersetKey` on entries; version 8 `rating`
  /// and `note` on routine completions. Absent fields are ignored.
  final int version;

  bool get _v2 => version >= 2;
  bool get _v3 => version >= 3;
  bool get _v4 => version >= 4;
  bool get _v5 => version >= 5;
  bool get _v6 => version >= 6;
  bool get _v7 => version >= 7;
  bool get _v8 => version >= 8;

  /// Version 8's optional `rating` (RATE-5, BKP-8): null or a whole number
  /// 1 to 5; ignored in older files.
  int? _rating(Map<String, Object?> o, String p) {
    if (!_v8) return null;
    final r = o['rating'];
    if (r == null) return null;
    if (r is! int || !RatingRules.isValid(r)) {
      _fail('$p.rating', 'must be null or a whole number from 1 to 5');
      return null;
    }
    return r;
  }

  /// Version 8's optional completion `note`: null or text, trimmed; an
  /// empty one is none.
  String? _ratingNote(Map<String, Object?> o, String p) =>
      _v8 ? RatingRules.note(_optText(o, 'note', p)) : null;

  /// Version 7's optional `supersetKey` (SSET-8): null or a UUID,
  /// lower-cased; ignored in older files.
  String? _supersetKey(Map<String, Object?> o, String p) {
    if (!_v7) return null;
    final k = o['supersetKey'];
    if (k == null) return null;
    if (k is! String || !_uuid.hasMatch(k)) {
      _fail('$p.supersetKey', 'must be null or a UUID');
      return null;
    }
    return k.toLowerCase();
  }

  /// Version 4's optional `runId` (HOME-1 (sprint 8)): null or a UUID,
  /// lower-cased; ignored in older files.
  String? _runId(Map<String, Object?> o, String p) {
    if (!_v4) return null;
    final r = o['runId'];
    if (r == null) return null;
    if (r is! String || !_uuid.hasMatch(r)) {
      _fail('$p.runId', 'must be null or a UUID');
      return null;
    }
    return r.toLowerCase();
  }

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
    final fieldIds = <String>{};
    final fields = <CardioField>[];
    final fieldsByExercise = <String, Map<String, CardioField>>{};
    final exs = _list(json, 'exercises');
    for (var i = 0; i < exs.length; i++) {
      final o = exs[i];
      final p = 'exercises[$i]';
      final id = _id(o, p, exerciseIds);
      final typeName = o['type'];
      final type = ExerciseType.values
          .where(
            (t) =>
                t.name == typeName &&
                (_v3 || t != ExerciseType.cardio) &&
                (_v5 || t != ExerciseType.timed),
          )
          .firstOrNull;
      if (type == null) {
        _fail(
          '$p.type',
          _v5
              ? 'must be repsWeight, repsOnly, timed or cardio'
              : _v3
              ? 'must be repsWeight, repsOnly or cardio'
              : typeName == ExerciseType.cardio.name && _v2
              // EXPORT_FORMAT v3 step 2: the sprint 2 app never wrote
              // cardio, so a version 2 file with it is refused, not guessed.
              ? 'cardio from a version 2 backup cannot be imported'
              : 'must be repsWeight or repsOnly',
        );
      }
      final cardio = type == ExerciseType.cardio;
      final settings = _v2
          ? _exerciseSettings(o, p, cardio: cardio)
          : (rest: null, unit: null);
      final categoryId = o['categoryId'];
      if (categoryId != null &&
          (categoryId is! String ||
              !categoryIds.contains(categoryId.toLowerCase()))) {
        _fail('$p.categoryId', 'must be null or a category in this file');
      } else if (categoryId != null && cardio) {
        _fail('$p.categoryId', 'must be null for a cardio activity');
      }
      if (_v3) {
        final own = _cardioFields(o, p, id, cardio: cardio, seen: fieldIds);
        fields.addAll(own);
        fieldsByExercise[id] = {for (final f in own) f.id: f};
      }
      exerciseTypes[id] = type ?? ExerciseType.repsWeight;
      final count = _count(o, p, type ?? ExerciseType.repsWeight);
      exercises.add(
        Exercise(
          id: id,
          name: _name(o, p, NameRules.exerciseMaxLength),
          type: type ?? ExerciseType.repsWeight,
          useWeight: count.useWeight,
          timeGoalSeconds: count.goal,
          categoryId: categoryId is String && !cardio
              ? categoryId.toLowerCase()
              : null,
          hidden: _bool(o, 'hidden', p),
          createdAtMillis: _time(o, 'createdAt', p).utcMillis,
          restSeconds: settings.rest,
          weightUnit: settings.unit,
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
      final exerciseKey = exerciseId is String ? exerciseId.toLowerCase() : '';
      final type = exerciseTypes[exerciseKey];
      if (type == null) {
        _fail('$p.exerciseId', 'must be an exercise in this file');
      }
      final setsJson = o['sets'];
      final sets = <SetData>[];
      int? duration;
      var values = const <String, double>{};
      var intervals = const <CardioInterval>[];
      if (o['intervals'] != null) {
        _fail(
          '$p.intervals',
          _v2 && !_v3
              ? 'cardio from a version 2 backup cannot be imported'
              : 'is not part of this backup format',
        );
      } else if (type == ExerciseType.cardio) {
        // CARDIO-6: one duration and a value per field, no sets.
        if (setsJson != null) {
          _fail('$p.sets', 'must be absent for a cardio activity');
        }
        duration = _duration(o['durationSeconds'], '$p.durationSeconds');
        values = _values(
          o['values'],
          '$p.values',
          fieldsByExercise[exerciseKey] ?? const {},
        );
        if (_v6) {
          intervals = _intervals(
            o['cardioIntervals'],
            '$p.cardioIntervals',
            fieldsByExercise[exerciseKey] ?? const {},
            total: duration,
          );
        }
      } else if (o['durationSeconds'] != null ||
          o['values'] != null ||
          (_v6 && o['cardioIntervals'] != null)) {
        final key = o['durationSeconds'] != null
            ? 'durationSeconds'
            : o['values'] != null
            ? 'values'
            : 'cardioIntervals';
        _fail('$p.$key', 'must be absent for a strength exercise');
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
          final weight = _number(
            s['weightKg'],
            '$sp.weightKg',
            max: SetRules.maxWeightKg,
          );
          // Version 5 (TIME-4 (sprint 8)): a timed exercise's sets hold a
          // time and no reps.
          if (type == ExerciseType.timed) {
            if (s['reps'] != null) {
              _fail('$sp.reps', 'must be absent for a timed exercise');
            }
            final d = s['durationSeconds'];
            if (d is! int || d < 1 || d > SetRules.maxDurationSeconds) {
              _fail(
                '$sp.durationSeconds',
                'must be a whole number from 1 to '
                    '${SetRules.maxDurationSeconds}',
              );
            }
            sets.add(
              SetData.timed(
                durationSeconds: d is int ? d : 1,
                weightKg: weight,
              ),
            );
            continue;
          }
          if (s['durationSeconds'] != null) {
            _fail('$sp.durationSeconds', 'must be absent for a reps exercise');
          }
          final reps = s['reps'];
          if (reps is! int || reps < 1 || reps > NumberInput.maxValue) {
            _fail('$sp.reps', 'must be a whole number from 1 to 9999');
          }
          // Before version 5 the type decided the weight; since then Use
          // weight can change, so any reps set may have one (TIME-3).
          if (!_v5 && type == ExerciseType.repsOnly && weight != null) {
            _fail('$sp.weightKg', 'must be null for a reps-only exercise');
          }
          if (!_v5 &&
              type == ExerciseType.repsWeight &&
              s['weightKg'] == null) {
            _fail('$sp.weightKg', 'is required for a reps & weight exercise');
          }
          sets.add(SetData(reps: reps is int ? reps : 1, weightKg: weight));
        }
      }
      entries.add(
        BackupEntry(
          id: id,
          exerciseId: exerciseKey,
          performedAt: _time(o, 'performedAt', p),
          finishedAt: _time(o, 'finishedAt', p),
          notes: _optText(o, 'notes', p),
          sets: sets,
          durationSeconds: duration,
          values: values,
          runId: _runId(o, p),
          intervals: intervals,
          supersetKey: _supersetKey(o, p),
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
    final completions = _v3 ? _completions(json) : const <RoutineCompletion>[];

    return BackupData(
      categories: categories,
      exercises: exercises,
      entries: entries,
      bodyMeasurements: measurements,
      routines: routines,
      cardioFields: fields,
      routineCompletions: completions,
      exportedAt: IsoTime.parse(json['exportedAt']),
      settings: _settings(json['settings']),
    );
  }

  /// Version 5 exercise fields (TIME-1, TIME-2, TIME-4 (sprint 8)):
  /// `useWeight` (a boolean; absent means the type's sprint 7 meaning, so
  /// older files read as before) and `timeGoalSeconds` (null, or 0 to 3599
  /// for a timed exercise).
  ({bool useWeight, int? goal}) _count(
    Map<String, Object?> o,
    String p,
    ExerciseType type,
  ) {
    final byType = type == ExerciseType.repsWeight;
    if (!_v5) return (useWeight: byType, goal: null);
    var useWeight = byType;
    final w = o['useWeight'];
    if (w != null) {
      if (w is! bool) {
        _fail('$p.useWeight', 'must be true or false');
      } else if (w && type == ExerciseType.cardio) {
        _fail('$p.useWeight', 'must be false for a cardio activity');
      } else {
        useWeight = w;
      }
    }
    int? goal;
    final g = o['timeGoalSeconds'];
    if (g != null) {
      if (g is! int || g < 0 || g > ExerciseRules.maxTimeGoalSeconds) {
        _fail(
          '$p.timeGoalSeconds',
          'must be null or 0 to ${ExerciseRules.maxTimeGoalSeconds} seconds',
        );
      } else if (type != ExerciseType.timed) {
        _fail('$p.timeGoalSeconds', 'must be null for this exercise type');
      } else {
        goal = g;
      }
    }
    return (useWeight: useWeight, goal: goal);
  }

  /// Version 2 exercise fields (EXPORT_FORMAT v2): `restSeconds` (15..600 or
  /// null) and `weightUnit` (kg, lb or null); absent means null. Both must
  /// be null for a cardio activity (CARDIO-10). Sprint 2's `cardioMetrics`
  /// was always null and is ignored (removed in version 3).
  ({int? rest, WeightUnit? unit}) _exerciseSettings(
    Map<String, Object?> o,
    String p, {
    required bool cardio,
  }) {
    int? rest;
    final r = o['restSeconds'];
    // Version 4 (POP-4, Q90 (a)): 0 (no rest) to 3599; before, 15 to 600.
    final (lo, hi) = _v4
        ? (0, RestTimerLimits.exerciseMaxSeconds)
        : (RestTimerLimits.minSeconds, RestTimerLimits.maxSeconds);
    if (r != null) {
      if (r is! int || r < lo || r > hi) {
        _fail('$p.restSeconds', 'must be null or $lo to $hi seconds');
      } else if (cardio) {
        _fail('$p.restSeconds', 'must be null for a cardio activity');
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
        _fail('$p.weightUnit', 'must be null for a cardio activity');
        unit = null;
      }
    }
    return (rest: rest, unit: unit);
  }

  /// A cardio activity's `cardioFields` (version 3, CARDIO-3): presets at
  /// most once each, custom names unique within the activity. A strength
  /// exercise has none (absent, null or empty).
  List<CardioField> _cardioFields(
    Map<String, Object?> o,
    String p,
    String exerciseId, {
    required bool cardio,
    required Set<String> seen,
  }) {
    final raw = o['cardioFields'];
    if (!cardio) {
      if (raw != null && (raw is! List || raw.isNotEmpty)) {
        _fail('$p.cardioFields', 'must be empty for a strength exercise');
      }
      return const [];
    }
    if (raw is! List) {
      _fail('$p.cardioFields', 'must be a list for a cardio activity');
      return const [];
    }
    final out = <CardioField>[];
    final presets = <CardioPreset>{};
    final nameKeys = <String>{};
    for (var j = 0; j < raw.length; j++) {
      final f = raw[j];
      final fp = '$p.cardioFields[$j]';
      if (f is! Map<String, Object?>) {
        _fail(fp, 'must be an object');
        continue;
      }
      final id = _id(f, fp, seen);
      final kind = CardioFieldKind.values
          .where((k) => k.name == f['kind'])
          .firstOrNull;
      final position = f['position'];
      if (position is! int) _fail('$fp.position', 'must be a whole number');
      final hidden = _bool(f, 'hidden', fp);
      CardioPreset? preset;
      String? name;
      String? unit;
      double? step;
      // Version 6 (INT-6): a custom field's scope; absent or null reads as
      // per interval. Presets keep the catalog's and must have none.
      CardioScope? scope;
      final rawScope = _v6 ? f['scope'] : null;
      switch (kind) {
        case null:
          _fail('$fp.kind', 'must be preset or custom');
        case CardioFieldKind.preset:
          preset = CardioPreset.values
              .where((c) => c.name == f['presetKey'])
              .firstOrNull;
          if (preset == null) {
            _fail('$fp.presetKey', 'is not a known preset');
          } else if (!presets.add(preset)) {
            _fail('$fp.presetKey', 'is used twice in this activity');
          }
          for (final key in ['name', 'unit', 'step']) {
            if (f[key] != null) _fail('$fp.$key', 'must be null for a preset');
          }
          if (rawScope != null) {
            _fail('$fp.scope', 'must be null for a preset');
          }
        case CardioFieldKind.custom:
          if (f['presetKey'] != null) {
            _fail('$fp.presetKey', 'must be null for a custom field');
          }
          scope = rawScope == null
              ? CardioScope.interval
              : CardioScope.values.where((c) => c.name == rawScope).firstOrNull;
          if (scope == null) {
            _fail('$fp.scope', 'must be interval, session or null');
          }
          final rawName = f['name'];
          final rawUnit = f['unit'];
          final rawStep = f['step'];
          if (rawUnit != null && rawUnit is! String) {
            _fail('$fp.unit', 'must be text or null');
          }
          try {
            final spec = CardioRules.custom(
              name: rawName is String ? rawName : '',
              unit: rawUnit is String ? rawUnit : null,
              step: rawStep is num ? rawStep.toDouble() : double.nan,
              takenNameKeys: nameKeys,
            );
            name = spec.name;
            unit = spec.unit;
            step = spec.step;
            nameKeys.add(NameRules.key(spec.name!));
          } on InvalidCardioFieldException catch (e) {
            final key = e.reason == 'duplicate' ? 'name' : e.reason;
            _fail('$fp.$key', _fieldRule(e.reason));
          }
      }
      out.add(
        CardioField(
          id: id,
          exerciseId: exerciseId,
          preset: preset,
          name: name,
          unit: unit,
          step: step,
          position: position is int ? position : 0,
          hidden: hidden,
          customScope: scope,
        ),
      );
    }
    return out;
  }

  static String _fieldRule(String reason) => switch (reason) {
    'name' => 'must be 1 to 30 characters',
    'duplicate' => 'is used twice in this activity',
    'unit' => 'must be at most 12 characters',
    'step' => 'must be 0.1, 1, 5 or 10',
    _ => 'is not valid',
  };

  /// A cardio session's duration: a whole number of seconds, 1 to 24 h.
  int _duration(Object? v, String p) {
    if (v is! int || v < 1 || v > CardioRules.maxDurationSeconds) {
      _fail(p, 'must be a whole number from 1 to 86400');
      return 1;
    }
    return v;
  }

  /// A cardio session's `cardioIntervals` (version 6, INT-1): a list
  /// (empty for a session without intervals) whose durations add up to
  /// the session's [total].
  List<CardioInterval> _intervals(
    Object? json,
    String p,
    Map<String, CardioField> fields, {
    required int? total,
  }) {
    if (json == null) return const [];
    if (json is! List) {
      _fail(p, 'must be a list');
      return const [];
    }
    final out = <CardioInterval>[];
    var sum = 0;
    for (var j = 0; j < json.length; j++) {
      final v = json[j];
      final ip = '$p[$j]';
      if (v is! Map<String, Object?>) {
        _fail(ip, 'must be an object');
        continue;
      }
      final d = _duration(v['durationSeconds'], '$ip.durationSeconds');
      sum += d;
      out.add(
        CardioInterval(
          durationSeconds: d,
          values: _values(v['values'] ?? const [], '$ip.values', fields),
        ),
      );
    }
    if (out.isNotEmpty && total != null && sum != total) {
      _fail(p, 'durations must add up to durationSeconds');
    }
    return out;
  }

  /// A cardio session's `values` against its activity's [fields].
  Map<String, double> _values(
    Object? json,
    String p,
    Map<String, CardioField> fields,
  ) {
    if (json is! List) {
      _fail(p, 'must be a list');
      return const {};
    }
    final out = <String, double>{};
    for (var j = 0; j < json.length; j++) {
      final v = json[j];
      final vp = '$p[$j]';
      if (v is! Map<String, Object?>) {
        _fail(vp, 'must be an object');
        continue;
      }
      final rawId = v['fieldId'];
      final field = rawId is String ? fields[rawId.toLowerCase()] : null;
      if (field == null) {
        _fail('$vp.fieldId', "must be one of the activity's fields");
        continue;
      }
      if (out.containsKey(field.id)) {
        _fail('$vp.fieldId', 'is used twice in this session');
        continue;
      }
      final value = v['value'];
      if (value is! num) {
        _fail('$vp.value', 'must be a number');
        continue;
      }
      try {
        CardioRules.checkValue(field, value.toDouble());
        out[field.id] = value.toDouble();
      } on InvalidCardioValueException catch (e) {
        _fail(
          '$vp.value',
          e.reason == 'whole'
              ? 'must be a whole number'
              : 'must be between 0 and '
                    '${_n(CardioRules.maxStored(field.preset))}',
        );
      }
    }
    return out;
  }

  /// Routine completions (version 3, ROUT-16). `routineId` may be null or
  /// name a routine that is in neither the file nor the app (the importer
  /// then stores null).
  List<RoutineCompletion> _completions(Map<String, Object?> json) {
    final ids = <String>{};
    final out = <RoutineCompletion>[];
    final list = _list(json, 'routineCompletions');
    for (var i = 0; i < list.length; i++) {
      final o = list[i];
      final p = 'routineCompletions[$i]';
      final id = _id(o, p, ids);
      final routineId = o['routineId'];
      if (routineId != null &&
          (routineId is! String || !_uuid.hasMatch(routineId))) {
        _fail('$p.routineId', 'must be null or a UUID');
      }
      final raw = o['routineName'];
      if (raw is! String ||
          NameRules.validate(raw, maxLength: NameRules.routineMaxLength) !=
              null) {
        _fail('$p.routineName', 'must be 1 to 40 characters');
      }
      final started = _time(o, 'startedAt', p);
      final finished = _time(o, 'finishedAt', p);
      if (finished.utcMillis < started.utcMillis) {
        _fail('$p.finishedAt', 'must not be before startedAt');
      }
      out.add(
        RoutineCompletion(
          id: id,
          routineId: routineId is String ? routineId.toLowerCase() : null,
          routineName: raw is String ? NameRules.normalize(raw) : '',
          startedAtMillis: started.utcMillis,
          finishedAt: finished,
          runId: _runId(o, p),
          rating: _rating(o, p),
          note: _ratingNote(o, p),
        ),
      );
    }
    return out;
  }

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
      // Version 7 (SSET-1): exercises of this routine, never the last
      // (a link joins an exercise with the next one).
      final linked = <String>{};
      final rawLinks = _v7 ? o['linkedWithNext'] : null;
      if (rawLinks != null) {
        if (rawLinks is! List) {
          _fail('$p.linkedWithNext', 'must be a list of exercise ids');
        } else {
          for (final x in rawLinks) {
            final key = x is String ? x.toLowerCase() : null;
            final at = key == null ? -1 : exercises.indexOf(key);
            if (at < 0 || at == exercises.length - 1) {
              _fail(
                '$p.linkedWithNext',
                'must only name exercises of the routine but its last',
              );
            } else {
              linked.add(key!);
            }
          }
        }
      }
      out.add(
        Routine(
          id: id,
          name: _name(o, p, NameRules.routineMaxLength),
          createdAtMillis: _time(o, 'createdAt', p).utcMillis,
          exerciseIds: exercises,
          linkedNext: linked,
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
      mode: pick(ModeSetting.values, s['theme'], ModeSetting.defaultValue),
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
