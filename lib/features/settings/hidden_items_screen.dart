import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_scaffold.dart';
import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/section_label.dart';

final _hiddenExercisesProvider =
    StreamProvider.autoDispose<List<ExerciseSummary>>(
      (ref) => ref.watch(exerciseRepositoryProvider).watchHiddenSummaries(),
    );

final _hiddenCategoriesProvider =
    StreamProvider.autoDispose<List<CategoryWithCount>>(
      (ref) => ref.watch(categoryRepositoryProvider).watchHiddenWithCounts(),
    );

/// One row on the Hidden items screen.
typedef _HiddenRow = ({String id, String name, String meta});

/// Hidden items (wireframe 28, PRODUCT_SPEC SET-7, EX-6, EX-11).
///
/// A restored row stays in place with a muted "Restored" pill until the
/// screen is left, as in the wireframe, so the list doesn't jump.
class HiddenItemsScreen extends ConsumerStatefulWidget {
  const HiddenItemsScreen({super.key});

  @override
  ConsumerState<HiddenItemsScreen> createState() => _HiddenItemsScreenState();
}

class _HiddenItemsScreenState extends ConsumerState<HiddenItemsScreen> {
  /// Rows seen while this screen is open, in first-seen order, so restored
  /// items keep their place after leaving the hidden lists.
  final _exercises = <String, _HiddenRow>{};
  final _categories = <String, _HiddenRow>{};
  final _restored = <String>{};

  void _merge(Map<String, _HiddenRow> into, List<_HiddenRow> rows) {
    for (final r in rows) {
      into[r.id] = r;
    }
  }

  Future<void> _restoreExercise(String id) async {
    setState(() => _restored.add(id));
    await ref.read(exerciseRepositoryProvider).setHidden(id, hidden: false);
  }

  Future<void> _restoreCategory(String id) async {
    setState(() => _restored.add(id));
    await ref.read(categoryRepositoryProvider).setHidden(id, hidden: false);
  }

  @override
  Widget build(BuildContext context) {
    final dates = ref.watch(dateFormatterProvider);
    final exercises = ref.watch(_hiddenExercisesProvider).value;
    final categories = ref.watch(_hiddenCategoriesProvider).value;
    if (exercises != null) {
      _merge(_exercises, [
        for (final s in exercises)
          (
            id: s.exercise.id,
            name: s.exercise.name,
            meta: [
              ?s.category?.name,
              if (s.lastCompleted case final last?)
                Strings.lastLogged(dates.mediumDate(last.localDate)),
            ].join(Strings.metaSeparator),
          ),
      ]);
    }
    if (categories != null) {
      _merge(_categories, [
        for (final c in categories)
          (
            id: c.category.id,
            name: c.category.name,
            meta: Strings.exerciseCount(c.exerciseCount),
          ),
      ]);
    }
    final text = context.text;
    final loaded = exercises != null && categories != null;

    return AppScaffold(
      title: Strings.titleHiddenItems,
      leading: AppBarLeading.back,
      leadingSemanticLabel: Strings.backToSettings,
      detailTitle: true,
      body: !loaded
          ? const SizedBox.shrink()
          : CustomScrollView(
              // Lazy: each section builds only the rows on screen.
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.screen,
                    0,
                    AppSpace.screen,
                    AppSpace.xxl,
                  ),
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpace.xxs),
                          child: Text(
                            Strings.hiddenIntro,
                            style: text.paragraph,
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SectionLabel(Strings.hiddenExercises),
                      ),
                      _section(
                        _exercises.values.toList(),
                        Strings.hiddenNoExercises,
                        _restoreExercise,
                      ),
                      const SliverToBoxAdapter(
                        child: SectionLabel(Strings.hiddenCategories, top: 24),
                      ),
                      _section(
                        _categories.values.toList(),
                        Strings.hiddenNoCategories,
                        _restoreCategory,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _section(
    List<_HiddenRow> rows,
    String emptyText,
    Future<void> Function(String id) onRestore,
  ) {
    if (rows.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpace.xxs),
          child: Text(emptyText, style: context.text.secondary),
        ),
      );
    }
    return SliverList.separated(
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.sm),
      itemBuilder: (context, i) => _HiddenItemCard(
        row: rows[i],
        restored: _restored.contains(rows[i].id),
        onRestore: () => onRestore(rows[i].id),
      ),
    );
  }
}

class _HiddenItemCard extends StatelessWidget {
  const _HiddenItemCard({
    required this.row,
    required this.restored,
    required this.onRestore,
  });

  final _HiddenRow row;
  final bool restored;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final meta = restored ? Strings.restored : row.meta;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.rowMinHeight),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: t.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.name, style: text.rowTitle),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(meta, style: text.secondary),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpace.md),
          _RestorePill(restored: restored, onPressed: onRestore),
        ],
      ),
    );
  }
}

class _RestorePill extends StatelessWidget {
  const _RestorePill({required this.restored, required this.onPressed});

  final bool restored;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.chip);
    return Semantics(
      button: true,
      enabled: !restored,
      child: Material(
        color: restored ? Colors.transparent : t.accent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: restored ? t.line : t.accent),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: restored ? null : onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.chipHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              child: Center(
                widthFactor: 1,
                child: Text(
                  restored ? Strings.restored : Strings.restore,
                  style: context.text.chip.copyWith(
                    fontWeight: FontWeight.w700,
                    color: restored ? t.muted : t.onAccent,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
