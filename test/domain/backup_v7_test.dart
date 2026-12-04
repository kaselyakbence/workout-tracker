import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';

import 'backup_test.dart' show encode;
import 'backup_v2_test.dart' show problemsOf;
import 'backup_v3_test.dart' show v3;
import 'backup_v6_test.dart' show fixtureV6;

String fixtureV7() => File('test/fixtures/backup_v7.json').readAsStringSync();

Map<String, Object?> v7Json() =>
    jsonDecode(fixtureV7()) as Map<String, Object?>;

/// The fixture's superset: Plank and Pull-up on 11 Oct share a key, and
/// "Upper day" links Bench Press with Pull-up.
final bench = v3(101);
final pullUp = v3(102);
final plank = v3(105);
final upperDay = v3(402);
final plankSession = v3(211);
final pullUpSession = v3(213);
final supersetKey = v3(901);

/// Backup version 7 (sprint 8, phase Y7): a routine's `linkedWithNext`
/// (SSET-1) and an entry's `supersetKey` (SSET-8). Everything else is
/// version 6.
void main() {
  Map<String, Object?> routine(Map<String, Object?> json, String id) =>
      (json['routines']! as List).cast<Map<String, Object?>>().singleWhere(
        (r) => r['id'] == id,
      );

  group('decode version 7', () {
    test('links and superset keys', () {
      final d = BackupCodec.decode(fixtureV7());
      final upper = d.routines.singleWhere((r) => r.id == upperDay);
      expect(upper.exerciseIds, [bench, pullUp, plank]);
      expect(upper.linkedNext, {bench});
      final keys = {for (final e in d.entries) e.id: e.supersetKey};
      expect(keys[plankSession], supersetKey);
      expect(keys[pullUpSession], supersetKey);
      expect(keys.values.whereType<String>().length, 2);
    });

    test('a link must name an exercise of the routine, never the last', () {
      final json = v7Json();
      routine(json, upperDay)['linkedWithNext'] = [plank];
      expect(
        problemsOf(json),
        contains(
          'routines[1].linkedWithNext: must only name exercises of the '
          'routine but its last',
        ),
      );
      routine(json, upperDay)['linkedWithNext'] = 'x';
      expect(
        problemsOf(json),
        contains('routines[1].linkedWithNext: must be a list of exercise ids'),
      );
    });

    test('a superset key is null or a UUID', () {
      final json = v7Json();
      (json['entries']! as List)
              .cast<Map<String, Object?>>()
              .first['supersetKey'] =
          'abc';
      expect(
        problemsOf(json),
        contains('entries[0].supersetKey: must be null or a UUID'),
      );
    });
  });

  group('older versions', () {
    test('version 6 has no links and no keys; the fields are ignored', () {
      final json = jsonDecode(fixtureV6()) as Map<String, Object?>;
      (json['routines']! as List)
          .cast<Map<String, Object?>>()
          .first['linkedWithNext'] = [
        'not even checked',
      ];
      final d = BackupCodec.decode(jsonEncode(json));
      expect([for (final r in d.routines) r.linkedNext], [isEmpty]);
      expect(d.entries.every((e) => e.supersetKey == null), isTrue);
    });
  });

  group('encode version 7', () {
    test('export then decode gives the same data (round trip)', () {
      final d = BackupCodec.decode(fixtureV7());
      final text = encode(d);
      expect(text, contains('"schemaVersion": 7'));
      expect(text, contains('"linkedWithNext"'));
      final again = BackupCodec.decode(text);
      expect(
        [for (final r in again.routines) r.linkedNext.toList()],
        [for (final r in d.routines) r.linkedNext.toList()],
      );
      expect(
        [for (final e in again.entries) e.supersetKey],
        [for (final e in d.entries) e.supersetKey],
      );
    });
  });
}
