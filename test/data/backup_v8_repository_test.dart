import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../domain/backup_v8_test.dart';
import '../helpers/test_db.dart';
import 'backup_repository_test.dart' show counts, exportText, planFor;

/// Backup version 8 against the database (sprint 9, Z1): the rating and
/// note of a finished run survive an import and an export (BKP-8).
void main() {
  Future<Map<String, (int?, String?)>> ratings(TestRepos r) async => {
    for (final c in await r.db.select(r.db.routineCompletions).get())
      c.id: (c.rating, c.note),
  };

  Future<RoutineCompletion?> byId(TestRepos r, String id) =>
      r.completions.watchById(id).first;

  test('the version 8 fixture imports with its ratings and notes', () async {
    final r = TestRepos();
    await r.backup.apply(await planFor(r, fixtureV8()));
    expect(await ratings(r), {
      coreDay: (4, coreNote),
      oldLegs: (null, 'Short on sleep.'),
      deletedDay: (2, null),
      quickCore: (null, null),
    });
  });

  test('export then import into an empty database reproduces the data '
      '(round trip)', () async {
    final a = TestRepos();
    await a.backup.apply(await planFor(a, fixtureV8()));
    final text = await exportText(a);
    final b = TestRepos();
    await b.backup.apply(await planFor(b, text));
    expect(await counts(b.db), await counts(a.db));
    expect(await ratings(b), await ratings(a));
    expect(await exportText(b), text);
  });

  test('importing the same file twice changes nothing the second '
      'time', () async {
    final r = TestRepos();
    await r.backup.apply(await planFor(r, fixtureV8()));
    final again = await planFor(r, fixtureV8());
    expect(again.isEmpty, isTrue);
  });

  test('an import never changes a completion already on the phone: a file '
      'without the rating does not clear it, another one does not replace '
      'it', () async {
    final r = TestRepos();
    final older = File('test/fixtures/backup_v7.json').readAsStringSync();
    await r.backup.apply(await planFor(r, older));
    expect((await byId(r, coreDay))!.rating, isNull);
    await r.completions.rate(coreDay, rating: 3, note: 'Mine');

    // The older file of the same runs, then a newer one with other ratings.
    await r.backup.apply(await planFor(r, older));
    await r.backup.apply(await planFor(r, fixtureV8()));
    final kept = (await byId(r, coreDay))!;
    expect((kept.rating, kept.note), (3, 'Mine'));
  });

  for (var v = 1; v <= 7; v++) {
    final name = v == 2 ? 'backup_v2_export' : 'backup_v$v';
    test('$name.json still imports, its completions unrated', () async {
      final r = TestRepos();
      final text = File('test/fixtures/$name.json').readAsStringSync();
      final plan = await planFor(r, text);
      expect(plan.isEmpty, isFalse);
      await r.backup.apply(plan);
      for (final rating in (await ratings(r)).values) {
        expect(rating, (null, null));
      }
    });
  }
}
