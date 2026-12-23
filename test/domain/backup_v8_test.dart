import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';

import 'backup_test.dart' show encode;
import 'backup_v2_test.dart' show problemsOf;
import 'backup_v3_test.dart' show v3;
import 'backup_v7_test.dart' show fixtureV7;

String fixtureV8() => File('test/fixtures/backup_v8.json').readAsStringSync();

Map<String, Object?> v8Json() =>
    jsonDecode(fixtureV8()) as Map<String, Object?>;

/// The fixture's completions: Core day rated 4 with a note, Old legs with
/// a note only, Deleted day with 2 stars only, Quick core unrated.
final coreDay = v3(601);
final oldLegs = v3(602);
final deletedDay = v3(603);
final quickCore = v3(604);
const coreNote =
    'Landmine felt strong. Halo was a bit heavy, but I kept the form.';

/// Backup version 8 (sprint 9, phase Z1): `rating` and `note` on a routine
/// completion (BKP-8). Everything else is version 7.
void main() {
  Map<String, Object?> completion(Map<String, Object?> json, int i) =>
      (json['routineCompletions']! as List)[i] as Map<String, Object?>;

  Map<String, (int?, String?)> ratings(BackupData d) => {
    for (final c in d.routineCompletions) c.id: (c.rating, c.note),
  };

  test('decode: score and note, note only, score only, neither', () {
    expect(ratings(BackupCodec.decode(fixtureV8())), {
      coreDay: (4, coreNote),
      oldLegs: (null, 'Short on sleep.'),
      deletedDay: (2, null),
      quickCore: (null, null),
    });
  });

  test('absent fields read as unrated', () {
    final json = v8Json();
    completion(json, 0)
      ..remove('rating')
      ..remove('note');
    expect(ratings(BackupCodec.decode(jsonEncode(json)))[coreDay], (
      null,
      null,
    ));
  });

  test('a score outside 1 to 5 is refused, 0 included', () {
    for (final bad in <Object>[0, 6, -1, 3.5, '4', true]) {
      final json = v8Json();
      completion(json, 0)['rating'] = bad;
      expect(
        problemsOf(json),
        contains(
          'routineCompletions[0].rating: must be null or a whole number '
          'from 1 to 5',
        ),
        reason: '$bad',
      );
    }
  });

  test('a note must be text; it is trimmed and blank is none', () {
    final json = v8Json();
    completion(json, 0)['note'] = 5;
    expect(
      problemsOf(json),
      contains('routineCompletions[0].note: must be text or null'),
    );
    completion(json, 0)['note'] = '  hi ';
    completion(json, 1)['note'] = '   ';
    final d = ratings(BackupCodec.decode(jsonEncode(json)));
    expect(d[coreDay], (4, 'hi'));
    expect(d[oldLegs], (null, null));
  });

  test('version 7 completions are unrated; the fields are ignored', () {
    final json = jsonDecode(fixtureV7()) as Map<String, Object?>;
    completion(json, 0)
      ..['rating'] = 'not even checked'
      ..['note'] = 7;
    final d = BackupCodec.decode(jsonEncode(json));
    expect(d.routineCompletions, isNotEmpty);
    expect(ratings(d).values.toSet(), {(null, null)});
  });

  test('export then decode gives the same data (round trip)', () {
    final d = BackupCodec.decode(fixtureV8());
    final text = encode(d);
    expect(text, contains('"schemaVersion": 8'));
    expect(ratings(BackupCodec.decode(text)), ratings(d));
  });
}
