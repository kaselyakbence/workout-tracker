import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/exercise_filter.dart';
import 'package:workoutlog/domain/models/models.dart';

ExerciseSummary summary(String name, [String? categoryId]) => ExerciseSummary(
  exercise: Exercise(
    id: name,
    name: name,
    type: ExerciseType.repsWeight,
    categoryId: categoryId,
    hidden: false,
    createdAtMillis: 0,
  ),
  category: categoryId == null
      ? null
      : Category(
          id: categoryId,
          name: categoryId,
          hidden: false,
          createdAtMillis: 0,
        ),
  lastCompleted: null,
  topSet: null,
);

void main() {
  final all = [
    summary('Bench Press', 'chest'),
    summary('Incline Press', 'chest'),
    summary('Squat', 'legs'),
    summary('Plank'),
  ];
  List<String> names(List<ExerciseSummary> l) => [
    for (final s in l) s.exercise.name,
  ];

  group('filterExercises (EX-9)', () {
    test('no filter keeps everything in order', () {
      expect(names(filterExercises(all)), names(all));
    });

    test('case-insensitive substring on the name', () {
      expect(names(filterExercises(all, query: ' PRESS ')), [
        'Bench Press',
        'Incline Press',
      ]);
      expect(names(filterExercises(all, query: 'lan')), ['Plank']);
    });

    test('category filter', () {
      expect(names(filterExercises(all, categoryId: 'legs')), ['Squat']);
    });

    test('search AND category', () {
      expect(names(filterExercises(all, query: 'bench', categoryId: 'chest')), [
        'Bench Press',
      ]);
      expect(
        filterExercises(all, query: 'squat', categoryId: 'chest'),
        isEmpty,
      );
    });

    test('exercises without a (visible) category never match a category', () {
      expect(names(filterExercises(all, categoryId: 'chest')), [
        'Bench Press',
        'Incline Press',
      ]);
    });
  });

  group('categoryFilterOptions (CAT-2)', () {
    Category cat(String id, String name, {bool hidden = false}) =>
        Category(id: id, name: name, hidden: hidden, createdAtMillis: 0);

    test('All first with every exercise, then categories by name', () {
      final options = categoryFilterOptions(all, [
        cat('legs', 'Legs'),
        cat('chest', 'chest'),
      ]);
      expect(
        [for (final o in options) o.category?.name],
        [null, 'chest', 'Legs'],
      );
      expect([for (final o in options) o.count], [4, 2, 1]);
    });

    test('a category with no exercises stays listed with 0', () {
      final options = categoryFilterOptions(all, [
        cat('chest', 'Chest'),
        cat('abs', 'Abs'),
      ]);
      expect(options[1].category!.name, 'Abs');
      expect(options[1].count, 0);
    });

    test('hidden categories are not listed', () {
      final options = categoryFilterOptions(all, [
        cat('chest', 'Chest'),
        cat('legs', 'Legs', hidden: true),
      ]);
      expect([for (final o in options) o.category?.name], [null, 'Chest']);
    });

    test('no categories: only All', () {
      final options = categoryFilterOptions(all, const []);
      expect(options.single.category, isNull);
      expect(options.single.count, 4);
    });
  });

  group('activeCategoryFilter (CAT-2, CAT-5)', () {
    final visible = [
      const Category(
        id: 'chest',
        name: 'Chest',
        hidden: false,
        createdAtMillis: 0,
      ),
    ];

    test('keeps a visible selection', () {
      expect(activeCategoryFilter('chest', visible), 'chest');
    });

    test('falls back to All when the category is gone or hidden', () {
      expect(activeCategoryFilter('legs', visible), isNull);
      expect(activeCategoryFilter(null, visible), isNull);
    });
  });

  group('pickerGroups (FIX-30b)', () {
    final cardio = [summary('Stairmaster'), summary('Rowing machine')];

    /// [exercises, cardio] (lists, not a record: record == compares lists
    /// by identity).
    List<List<String>> groups(PickerFilter filter, {String query = ''}) {
      final g = pickerGroups(all, cardio, filter: filter, query: query);
      return [names(g.exercises), names(g.cardio)];
    }

    test('All shows both groups', () {
      expect(groups(PickerFilter.all), [
        names(all),
        ['Stairmaster', 'Rowing machine'],
      ]);
    });

    test('the Cardio chip shows only cardio activities', () {
      expect(groups(PickerFilter.cardio), [
        <String>[],
        ['Stairmaster', 'Rowing machine'],
      ]);
    });

    test('a category chip hides cardio', () {
      expect(groups(const PickerFilter.category('chest')), [
        ['Bench Press', 'Incline Press'],
        <String>[],
      ]);
    });

    test('the search applies to both groups', () {
      expect(groups(PickerFilter.all, query: 'ROW'), [
        <String>[],
        ['Rowing machine'],
      ]);
      expect(groups(PickerFilter.all, query: 'press'), [
        ['Bench Press', 'Incline Press'],
        <String>[],
      ]);
    });

    test('filters compare by value', () {
      expect(
        const PickerFilter.category('legs'),
        const PickerFilter.category('legs'),
      );
      expect(PickerFilter.cardio, isNot(PickerFilter.all));
    });
  });

  test('pickerCategories: each category once, sorted ignoring case', () {
    final chips = pickerCategories([
      summary('Squat', 'legs'),
      summary('Bench Press', 'Chest'),
      summary('Plank'),
      summary('Incline Press', 'Chest'),
      summary('Crunch', 'abs'),
    ]);
    expect([for (final c in chips) c.name], ['abs', 'Chest', 'legs']);
  });
}
