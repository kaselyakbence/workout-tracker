import 'package:flutter_test/flutter_test.dart';

import '../domain/backup_v7_test.dart';
import '../helpers/test_db.dart';
import 'backup_repository_test.dart' show counts, exportText, planFor;

/// Backup version 7 against the database (sprint 8, Y7): superset links
/// and keys survive an import and an export (SSET-1, SSET-8).
void main() {
  test('the version 7 fixture imports with its links and keys', () async {
    final r = TestRepos();
    await r.backup.apply(await planFor(r, fixtureV7()));
    final upper = (await r.routines.byId(upperDay))!;
    expect(upper.linkedNext, {bench});
    expect(
      (await r.entries.byId(plankSession))!.entry.supersetKey,
      supersetKey,
    );
    expect(
      (await r.entries.byId(pullUpSession))!.entry.supersetKey,
      supersetKey,
    );
  });

  test('export then import into an empty database reproduces the data '
      '(round trip)', () async {
    final a = TestRepos();
    await a.backup.apply(await planFor(a, fixtureV7()));
    final text = await exportText(a);
    final b = TestRepos();
    await b.backup.apply(await planFor(b, text));
    expect(await counts(b.db), await counts(a.db));
    expect(await exportText(b), text);
  });

  test(
    'importing the same file twice changes nothing the second time',
    () async {
      final r = TestRepos();
      await r.backup.apply(await planFor(r, fixtureV7()));
      final before = await counts(r.db);
      final again = await planFor(r, fixtureV7());
      expect(again.isEmpty, isTrue);
      await r.backup.apply(again);
      expect(await counts(r.db), before);
    },
  );
}
