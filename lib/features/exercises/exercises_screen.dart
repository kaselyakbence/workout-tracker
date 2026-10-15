import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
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
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_fab.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/pill_chip.dart';
import 'new_exercise_sheet.dart';

final _summariesProvider = StreamProvider.autoDispose<List<ExerciseSummary>>(
  (ref) => ref.watch(exerciseRepositoryProvider).watchSummaries(),
);

final _chipCategoriesProvider = StreamProvider.autoDispose<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchVisible(),
);

/// Exercises list (wireframes 3 and 16, PRODUCT_SPEC EX-8, EX-9).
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
        ref.watch(_chipCategoriesProvider).value ?? const <Category>[];
    // A selected category that was hidden meanwhile falls back to "All".
    final categoryId = categories.any((c) => c.id == _categoryId)
        ? _categoryId
        : null;
    final isEmpty = summaries.value?.isEmpty ?? false;

    return AppScaffold(
      title: Strings.navExercises,
      floatingActionButton: isEmpty
          ? null
          : AppFab(
              semanticLabel: Strings.addExercise,
              onPressed: () => showNewExerciseSheet(context),
            ),
      body: switch (summaries) {
        AsyncData(:final value) when value.isEmpty => EmptyState(
          icon: AppIcons.barbell,
          title: Strings.exercisesEmptyTitle,
          message: Strings.exercisesEmptyBody,
          actionLabel: Strings.addExercise,
          onAction: () => showNewExerciseSheet(context),
        ),
        AsyncData(:final value) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.xxs,
                AppSpace.screen,
                0,
              ),
              child: SearchField(
                controller: _query,
                placeholder: Strings.searchExercises,
                semanticLabel: Strings.filterExercises,
                leading: AppIcon(
                  AppIcons.search,
                  size: AppSize.iconSmall,
                  color: context.tokens.muted,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            _CategoryChips(
              categories: categories,
              selectedId: categoryId,
              onChanged: (id) => setState(() => _categoryId = id),
            ),
            Expanded(
              child: _ExerciseList(
                items: filterExercises(
                  value,
                  query: _query.text,
                  categoryId: categoryId,
                ),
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

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selectedId,
    required this.onChanged,
  });

  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    // Left-aligned even when the chips are narrower than the screen (only
    // "All", with no categories yet).
    return Align(alignment: Alignment.centerLeft, child: _scroller());
  }

  Widget _scroller() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        14,
        AppSpace.screen,
        6,
      ),
      child: Row(
        children: [
          PillChip(
            label: Strings.filterAll,
            selected: selectedId == null,
            onPressed: () => onChanged(null),
          ),
          for (final c in categories) ...[
            const SizedBox(width: AppSpace.xs),
            PillChip(
              label: c.name,
              selected: c.id == selectedId,
              onPressed: () => onChanged(c.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExerciseList extends ConsumerWidget {
  const _ExerciseList({required this.items});

  final List<ExerciseSummary> items;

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
      itemBuilder: (context, i) => _ExerciseRow(item: items[i], today: today),
    );
  }
}

class _ExerciseRow extends ConsumerWidget {
  const _ExerciseRow({required this.item, required this.today});

  final ExerciseSummary item;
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
      onTap: () => context.push(Routes.exercise(item.exercise.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.exercise.name, style: text.rowTitle),
                if (meta.isNotEmpty) ...[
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
                  numbers.topSet(top.reps, top.weightKg, unit),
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
