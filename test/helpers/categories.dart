import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/features/exercises/category_filter.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';

/// Finds [text] inside the open bottom sheet.
Finder inSheet(String text) =>
    find.descendant(of: find.byType(AppBottomSheet), matching: find.text(text));

/// Opens the Exercises category filter sheet (CAT-2).
Future<void> openCategoryFilter(WidgetTester tester) async {
  await tester.tap(find.byType(CategoryFilterPill));
  await tester.pumpAndSettle();
}

/// Opens the filter sheet and picks [name] ([Strings.allExercises] for
/// All); the sheet closes on the tap.
Future<void> pickCategory(WidgetTester tester, String name) async {
  await openCategoryFilter(tester);
  await tester.tap(inSheet(name));
  await tester.pumpAndSettle();
}
