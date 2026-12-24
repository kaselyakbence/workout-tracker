import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/gestures/main_pager.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/relative_time.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/exercise_filter.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/models/models.dart';
import '../../domain/running_items.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/list_search_row.dart';
import '../logging/running_items.dart';
import 'category_filter.dart';
import 'new_exercise_sheet.dart';

final _summariesProvider = StreamProvider.autoDispose<List<ExerciseSummary>>(
  (ref) => ref.watch(exerciseRepositoryProvider).watchSummaries(),
);

final _filterCategoriesProvider = StreamProvider.autoDispose<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchVisible(),
);

/// Exercises list (wireframes 3, 16 and 48, PRODUCT_SPEC EX-8, EX-9',
/// FIX-36).
///
/// The category filter lives in this state, so it starts at All each time
/// the screen is opened (CAT-2).
class ExercisesScreen extends ConsumerStatefulWidget {
  const ExercisesScreen({super.key});

  @override
  ConsumerState<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends ConsumerState<ExercisesScreen> {
  final _query = TextEditingController();
  String? _categoryId;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final summaries = ref.watch(_summariesProvider);
    final categories =
        ref.watch(_filterCategoriesProvider).value ?? const <Category>[];
    // A selected category that was hidden meanwhile falls back to "All".
    final categoryId = activeCategoryFilter(_categoryId, categories);
    final isEmpty = summaries.value?.isEmpty ?? false;
    final running = ref.watch(runningItemsProvider);

    // The body of the main pager's Exercises page and what its + does
    // (NAV-24).
    return MainPageBody(
      onAdd: isEmpty
          ? null
          // FIX-25: the filter's category (already None for All or a
          // category hidden meanwhile).
          : () => showNewExerciseSheet(context, categoryId: categoryId),
      child: switch (summaries) {
        AsyncData(:final value) when value.isEmpty => EmptyState(
          icon: AppIcons.barbell,
          title: Strings.exercisesEmptyTitle,
          message: Strings.exercisesEmptyBody,
          actionLabel: Strings.addExercise,
          onAction: () => showNewExerciseSheet(context),
          secondaryLabel: Strings.loadPresets,
          onSecondary: () => context.push(Routes.loadPresets),
        ),
        AsyncData(:final value) when running != null => Column(
          children: [
            // FIX-36: search and the category pill on one row.
            ListSearchRow(
              controller: _query,
              placeholder: Strings.searchExercises,
              semanticLabel: Strings.filterExercises,
              onChanged: (_) => setState(() {}),
              trailing: CategoryFilterPill(
                selectedName: [
                  for (final c in categories)
                    if (c.id == categoryId) c.name,
                ].firstOrNull,
                onPressed: () async {
                  final picked = await showCategoryFilterSheet(
                    context,
                    options: categoryFilterOptions(value, categories),
                    selectedId: categoryId,
                  );
                  if (picked != null && mounted) {
                    setState(() => _categoryId = picked.id);
                  }
                },
              ),
            ),
            Expanded(
              child: _ExerciseList(
                // LIVE-2, LIVE-5: running first, after search and filter.
                items: RunningItems.onTop(
                  filterExercises(
                    value,
                    query: _query.text,
                    categoryId: categoryId,
                  ),
                  running,
                ),
                running: running,
              ),
            ),
          ],
        ),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _ExerciseList extends ConsumerWidget {
  const _ExerciseList({required this.items, required this.running});

  final List<ExerciseSummary> items;
  final Map<String, RunningItem> running;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpace.screen),
        child: Text(
          Strings.exercisesNoMatch,
          textAlign: TextAlign.center,
          style: context.text.body.copyWith(color: context.tokens.muted),
        ),
      );
    }
    final today = LocalDate.fromDateTime(ref.watch(clockProvider).now());
    return ListView.separated(
      // Bottom padding keeps the last row clear of the FAB.
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        6,
        AppSpace.screen,
        104,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.sm),
      itemBuilder: (context, i) => _ExerciseRow(
        item: items[i],
        running: running[items[i].exercise.id],
        today: today,
      ),
    );
  }
}

class _ExerciseRow extends ConsumerWidget {
  const _ExerciseRow({
    required this.item,
    required this.running,
    required this.today,
  });

  final ExerciseSummary item;

  /// In progress (LIVE-3); `null` = not.
  final RunningItem? running;
  final LocalDate today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.text;
    // UNIT-11: the top set in the exercise's own unit.
    final unit = item.exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    final numbers = ref.watch(numberFormatterProvider);
    final last = item.lastCompleted;
    final running = this.running;
    final meta = [
      ?item.category?.name,
      if (last != null) formatRelativeAge(relativeAge(last.localDate, today)),
    ].join(Strings.metaSeparator);
    final top = item.topSet;

    return AppCard(
      minHeight: AppSize.rowMinHeight,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: 12,
      ),
      borderColor: running == null ? null : context.tokens.mark,
      borderWidth: running == null ? AppSize.border : AppSize.accentOutline,
      onTap: () => context.push(Routes.exercise(item.exercise.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.exercise.name, style: text.rowTitle),
                if (running != null) ...[
                  const SizedBox(height: 3),
                  RunningText(running, today: today),
                ] else if (meta.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(meta, style: text.secondary),
                ],
              ],
            ),
          ),
          if (top != null) ...[
            const SizedBox(width: AppSpace.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  numbers.topSet(top, unit, useWeight: item.exercise.useWeight),
                  style: text.mono,
                ),
                const SizedBox(height: 3),
                Text(Strings.topSet, style: text.caption),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
