import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../../core/ids.dart';
import '../../domain/errors.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories.dart';
import '../../domain/validation/names.dart';
import '../database/app_database.dart';
import '../mappers.dart';

final class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  $CategoriesTable get _t => _db.categories;

  Stream<List<Category>> _watchByHidden({required bool hidden}) {
    final q = _db.select(_t)
      ..where((c) => c.hidden.equals(hidden))
      ..orderBy([(c) => OrderingTerm.asc(c.nameKey)]);
    return _db.watchTables([
      _t,
    ], () async => [for (final r in await q.get()) r.toModel()]);
  }

  @override
  Stream<List<Category>> watchVisible() => _watchByHidden(hidden: false);

  @override
  Stream<List<Category>> watchHidden() => _watchByHidden(hidden: true);

  @override
  Stream<List<CategoryWithCount>> watchVisibleWithCounts() =>
      _watchWithCounts(hidden: false);

  @override
  Stream<List<CategoryWithCount>> watchAllWithCounts() => _watchWithCounts();

  /// Categories (all, or only those with [hidden]) with their count of
  /// visible exercises.
  Stream<List<CategoryWithCount>> _watchWithCounts({bool? hidden}) {
    final count = _db.exercises.id.count(
      filter: _db.exercises.hidden.equals(false),
    );
    final q =
        _db.select(_t).join([
            leftOuterJoin(
              _db.exercises,
              _db.exercises.categoryId.equalsExp(_t.id),
              useColumns: false,
            ),
          ])
          ..addColumns([count])
          ..where(
            hidden == null ? const Constant(true) : _t.hidden.equals(hidden),
          )
          ..groupBy([_t.id])
          ..orderBy([OrderingTerm.asc(_t.nameKey)]);
    return _db.watchTables([_t, _db.exercises], () async {
      return [
        for (final r in await q.get())
          (
            category: r.readTable(_t).toModel(),
            exerciseCount: r.read(count) ?? 0,
          ),
      ];
    });
  }

  @override
  Future<Category?> byId(String id) async => (await (_db.select(
    _t,
  )..where((c) => c.id.equals(id))).getSingleOrNull())?.toModel();

  /// Validates [raw] and checks uniqueness against all categories,
  /// including hidden ones, except [exceptId]. A category already named
  /// "Cardio" may keep its name ([keepsKey], Q37); no other may take it
  /// (FIX-30d).
  Future<String> _checkName(
    String raw, {
    String? exceptId,
    String? keepsKey,
  }) async {
    var error = NameRules.validateCategory(raw);
    if (error == NameError.reserved && keepsKey == NameRules.key(raw)) {
      error = null;
    }
    if (error != null) throw InvalidNameException(error);
    final clash =
        await (_db.select(_t)..where(
              (c) =>
                  c.nameKey.equals(NameRules.key(raw)) &
                  (exceptId == null
                      ? const Constant(true)
                      : c.id.equals(exceptId).not()),
            ))
            .getSingleOrNull();
    if (clash != null) {
      throw DuplicateNameException(clashesWithHidden: clash.hidden);
    }
    return NameRules.normalize(raw);
  }

  @override
  Future<Category> create(String name) => _db.transaction(() async {
    final normalized = await _checkName(name);
    final row = CategoriesCompanion.insert(
      id: newId(),
      name: normalized,
      nameKey: NameRules.key(normalized),
      createdAt: _clock.now().millisecondsSinceEpoch,
    );
    return (await _db.into(_t).insertReturning(row)).toModel();
  });

  @override
  Future<void> rename(String id, String name) => _db.transaction(() async {
    final current = await (_db.select(
      _t,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
    final normalized = await _checkName(
      name,
      exceptId: id,
      keepsKey: current?.nameKey,
    );
    final updated = await (_db.update(_t)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(normalized),
        nameKey: Value(NameRules.key(normalized)),
      ),
    );
    if (updated == 0) throw NotFoundException('category', id);
  });

  @override
  Future<void> setHidden(String id, {required bool hidden}) async {
    final updated = await (_db.update(_t)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(hidden: Value(hidden)),
    );
    if (updated == 0) throw NotFoundException('category', id);
  }
}
