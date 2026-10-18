import 'package:workoutlog/data/database/app_database.dart';

/// The structure of [db] for comparing a fresh database with a migrated
/// one: every object in `sqlite_master`, and the columns, foreign keys and
/// indexes of [tables]. Indexes compare by name (creation order differs).
Future<Map<String, Object?>> schemaStructure(
  AppDatabase db,
  List<String> tables,
) async {
  Future<List<Map<String, Object?>>> q(String sql) async => [
    for (final r in await db.customSelect(sql).get()) Map.of(r.data),
  ];
  final objects = await q(
    'SELECT type, name, tbl_name FROM sqlite_master '
    "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
  );
  final out = <String, Object?>{'objects': objects};
  for (final t in tables) {
    out['$t.columns'] = await q("PRAGMA table_info('$t')");
    out['$t.fks'] = await q("PRAGMA foreign_key_list('$t')");
    final indexes = await q("PRAGMA index_list('$t')")
      ..sort((a, b) => '${a['name']}'.compareTo('${b['name']}'))
      ..forEach((i) => i.remove('seq'));
    out['$t.indexes'] = indexes;
    for (final i in indexes) {
      out['$t.${i['name']}'] = await q("PRAGMA index_info('${i['name']}')");
    }
  }
  return out;
}
