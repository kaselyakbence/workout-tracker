import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../domain/backup_v6_test.dart';
import '../helpers/test_db.dart';
import 'backup_repository_test.dart' show counts, exportText, planFor;

/// Backup version 6 against the database (sprint 8, Y6): cardio intervals
/// and a custom field's scope survive an import and an export (INT-1,
/// INT-6, INT-12).
void main() {
  test('the version 6 fixture imports with its intervals and scopes', () async {
    final r = TestRepos();
    await r.backup.apply(await planFor(r, fixtureV6()));

    final e = (await r.entries.byId(intervalSession))!;
    expect(
      e.cardio,
      CardioData.ofIntervals(
        [
          CardioInterval(durationSeconds: 60, values: {level: 6}),
          CardioInterval(durationSeconds: 120, values: {level: 8}),
          CardioInterval(durationSeconds: 600, values: {level: 10}),
        ],
        values: {calories: 142, floors: 38},
      ),
    );
    final old = (await r.entries.byId(oldSession))!;
    expect(old.cardioIntervals, isEmpty);
    final fields = {for (final f in e.cardioFields) f.id: f};
    expect(fields[floors]!.scope, CardioScope.session);
  });

  test('export then import into an empty database reproduces the data '
      '(round trip)', () async {
    final a = TestRepos();
    await a.backup.apply(await planFor(a, fixtureV6()));
    final text = await exportText(a);
    final b = TestRepos();
    await b.backup.apply(await planFor(b, text));
    expect(await counts(b.db), await counts(a.db));
    expect((await counts(b.db))['cardio_session_intervals'], 3);
    expect(await exportText(b), text);
  });

  test(
    'importing the same file twice changes nothing the second time',
    () async {
      final r = TestRepos();
      await r.backup.apply(await planFor(r, fixtureV6()));
      final before = await counts(r.db);
      final again = await planFor(r, fixtureV6());
      expect(again.isEmpty, isTrue);
      await r.backup.apply(again);
      expect(await counts(r.db), before);
    },
  );
}
