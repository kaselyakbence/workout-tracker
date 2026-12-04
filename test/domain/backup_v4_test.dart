import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';

import 'backup_test.dart' show encode;
import 'backup_v2_test.dart' show problemsOf;
import 'backup_v3_test.dart' show fixtureV3, v3, v3Json;

String fixtureV4() => File('test/fixtures/backup_v4.json').readAsStringSync();

Map<String, Object?> v4Json() =>
    jsonDecode(fixtureV4()) as Map<String, Object?>;

/// Backup version 4 (sprint 8, phase Y2): the run link (HOME-1 (sprint 8))
/// on entries and completions, and an exercise's rest time 0 to 3599 s
/// (POP-4, Q90 (a)). Everything else is version 3.
void main() {
  final run = v3(701);

  group('decode version 4', () {
    test('entries and completions keep their run', () {
      final d = BackupCodec.decode(fixtureV4());
      final runs = {for (final e in d.entries) e.exerciseId: e.runId};
      expect(runs[v3(101)], run);
      expect(runs[v3(103)], run);
      expect(runs[v3(104)], isNull);
      final byName = {for (final c in d.routineCompletions) c.routineName: c};
      expect(byName['Core day']!.runId, run);
      expect(byName['Old legs']!.runId, isNull);
    });

    test('rest times 0 (no rest) and off the 15 s grid', () {
      final d = BackupCodec.decode(fixtureV4());
      final byId = {for (final x in d.exercises) x.id: x};
      expect(byId[v3(101)]!.restSeconds, 67);
      expect(byId[v3(102)]!.restSeconds, 0);
    });

    test('rest times above 59:59 are refused', () {
      final json = v4Json();
      ((json['exercises']! as List).first as Map)['restSeconds'] = 3600;
      expect(problemsOf(json), [
        'exercises[0].restSeconds: must be null or 0 to 3599 seconds',
      ]);
    });

    test('a run id must be null or a UUID', () {
      final json = v4Json();
      ((json['entries']! as List).first as Map)['runId'] = 'run1';
      ((json['routineCompletions']! as List).first as Map)['runId'] = 7;
      expect(problemsOf(json), [
        'entries[0].runId: must be null or a UUID',
        'routineCompletions[0].runId: must be null or a UUID',
      ]);
    });

    test('a newer version is refused', () {
      final json = v4Json()..['schemaVersion'] = BackupCodec.schemaVersion + 1;
      expect(
        () => BackupCodec.decode(jsonEncode(json)),
        throwsA(isA<NewerBackupException>()),
      );
    });
  });

  group('older files stay as they were', () {
    test('version 3: rest 0 is refused (15 to 600), a run id is ignored', () {
      final json = v3Json();
      ((json['exercises']! as List).first as Map)['restSeconds'] = 0;
      expect(problemsOf(json), [
        'exercises[0].restSeconds: must be null or 15 to 600 seconds',
      ]);
      final linked = v3Json();
      ((linked['entries']! as List).first as Map)['runId'] = v3(701);
      final d = BackupCodec.decode(jsonEncode(linked));
      expect(d.entries.every((e) => e.runId == null), isTrue);
    });

    test('version 3 imports with no run links', () {
      final d = BackupCodec.decode(fixtureV3());
      expect(d.entries.every((e) => e.runId == null), isTrue);
      expect(d.routineCompletions.every((c) => c.runId == null), isTrue);
    });
  });

  group('encode version 4', () {
    test('export then decode gives the same data (round trip)', () {
      final d = BackupCodec.decode(fixtureV4());
      final text = encode(d);
      expect(text, contains('"schemaVersion": 7'));
      expect(text, contains('"runId": "$run"'));
      final again = BackupCodec.decode(text);
      expect(
        [for (final e in again.entries) e.runId],
        [for (final e in d.entries) e.runId],
      );
      expect(
        [for (final c in again.routineCompletions) c.runId],
        [for (final c in d.routineCompletions) c.runId],
      );
      expect(
        [for (final x in again.exercises) x.restSeconds],
        [for (final x in d.exercises) x.restSeconds],
      );
    });
  });
}
