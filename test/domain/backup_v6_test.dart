import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/models/models.dart';

import 'backup_test.dart' show encode;
import 'backup_v2_test.dart' show problemsOf;
import 'backup_v3_test.dart' show v3;
import 'backup_v5_test.dart' show fixtureV5;

String fixtureV6() => File('test/fixtures/backup_v6.json').readAsStringSync();

Map<String, Object?> v6Json() =>
    jsonDecode(fixtureV6()) as Map<String, Object?>;

/// The fixture's Stairmaster: Level (per interval), Heart rate (hidden),
/// Calories and the custom Floors (whole session); Treadmill's custom
/// Effort counts per interval.
final stairmaster = v3(103);
final level = v3(501);
final calories = v3(503);
final floors = v3(504);
final effort = v3(514);
final intervalSession = v3(206);
final oldSession = v3(202);

/// Backup version 6 (sprint 8, phase Y6): a custom field's `scope` and a
/// cardio entry's `cardioIntervals` (INT-1, INT-6, INT-12). Everything
/// else is version 5.
void main() {
  Map<String, Object?> entry(Map<String, Object?> json, String id) =>
      (json['entries']! as List).cast<Map<String, Object?>>().singleWhere(
        (e) => e['id'] == id,
      );
  List<Map<String, Object?>> fieldsOf(Map<String, Object?> json, String id) =>
      ((json['exercises']! as List).cast<Map<String, Object?>>().singleWhere(
                (x) => x['id'] == id,
              )['cardioFields']!
              as List)
          .cast<Map<String, Object?>>();

  group('decode version 6', () {
    test('scopes: custom fields as stored, presets from the catalog', () {
      final d = BackupCodec.decode(fixtureV6());
      final byId = {for (final f in d.cardioFields) f.id: f};
      expect(byId[floors]!.scope, CardioScope.session);
      expect(byId[effort]!.scope, CardioScope.interval);
      expect(byId[level]!.customScope, isNull);
      expect(byId[calories]!.scope, CardioScope.session);
    });

    test('intervals and whole-session values; an old session has none', () {
      final d = BackupCodec.decode(fixtureV6());
      final e = d.entries.singleWhere((e) => e.id == intervalSession);
      expect(e.durationSeconds, 780);
      expect(e.intervals, [
        CardioInterval(durationSeconds: 60, values: {level: 6}),
        CardioInterval(durationSeconds: 120, values: {level: 8}),
        CardioInterval(durationSeconds: 600, values: {level: 10}),
      ]);
      expect(e.values, {calories: 142, floors: 38});
      final old = d.entries.singleWhere((e) => e.id == oldSession);
      expect(old.intervals, isEmpty);
      expect(old.values[level], 8);
    });

    test('interval durations must add up to the session', () {
      final json = v6Json();
      entry(json, intervalSession)['durationSeconds'] = 781;
      expect(
        problemsOf(json),
        contains(
          'entries[6].cardioIntervals: durations must add up to '
          'durationSeconds',
        ),
      );
    });

    test('an interval is at least 1 s; its values belong to the activity', () {
      final json = v6Json();
      final intervals =
          (entry(json, intervalSession)['cardioIntervals']! as List)
              .cast<Map<String, Object?>>();
      intervals[0]['durationSeconds'] = 0;
      (intervals[1]['values']! as List).add({'fieldId': v3(511), 'value': 1});
      final problems = problemsOf(json);
      expect(
        problems,
        contains(
          'entries[6].cardioIntervals[0].durationSeconds: must be a whole '
          'number from 1 to 86400',
        ),
      );
      expect(
        problems,
        contains(
          'entries[6].cardioIntervals[1].values[1].fieldId: must be one of '
          "the activity's fields",
        ),
      );
    });

    test('a scope is interval, session or null, and only on custom '
        'fields', () {
      final json = v6Json();
      fieldsOf(json, stairmaster)[0]['scope'] = 'session';
      fieldsOf(json, stairmaster)[3]['scope'] = 'sometimes';
      final problems = problemsOf(json);
      expect(
        problems.join('\n'),
        contains(
          'cardioFields[0].scope: must be '
          'null for a preset',
        ),
      );
      expect(
        problems.join('\n'),
        contains(
          'cardioFields[3].scope: must be '
          'interval, session or null',
        ),
      );
    });

    test('a missing scope reads as per interval', () {
      final json = v6Json();
      fieldsOf(json, stairmaster)[3].remove('scope');
      final d = BackupCodec.decode(jsonEncode(json));
      expect(
        d.cardioFields.singleWhere((f) => f.id == floors).scope,
        CardioScope.interval,
      );
    });

    test('intervals on a strength entry are refused', () {
      final json = v6Json();
      final strength = (json['entries']! as List)
          .cast<Map<String, Object?>>()
          .firstWhere((e) => e['sets'] != null);
      strength['cardioIntervals'] = <Object?>[];
      expect(
        problemsOf(json).join('\n'),
        contains('cardioIntervals: must be absent for a strength exercise'),
      );
    });
  });

  group('older versions (INT-12)', () {
    test('version 5 reads every session as one interval, custom fields '
        'per interval', () {
      final d = BackupCodec.decode(fixtureV5());
      expect(d.entries.every((e) => e.intervals.isEmpty), isTrue);
      expect(
        d.cardioFields.singleWhere((f) => f.id == floors).scope,
        CardioScope.interval,
      );
    });
  });

  group('encode version 6', () {
    test('export then decode gives the same data (round trip)', () {
      final d = BackupCodec.decode(fixtureV6());
      final text = encode(d);
      expect(text, contains('"schemaVersion": 6'));
      expect(text, contains('"cardioIntervals"'));
      final again = BackupCodec.decode(text);
      expect(
        [
          for (final e in again.entries) [e.intervals, e.values],
        ],
        [
          for (final e in d.entries) [e.intervals, e.values],
        ],
      );
      expect(
        [for (final f in again.cardioFields) (f.id, f.scope)],
        [for (final f in d.cardioFields) (f.id, f.scope)],
      );
    });
  });
}
