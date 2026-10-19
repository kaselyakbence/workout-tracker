import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/relative_time.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../domain/exercise_filter.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/pill_chip.dart';
import 'routine_providers.dart';

/// Picks exercises for a routine or a run.
///
/// Wireframe 35 (Swap): a 700 dp sheet with a note, search, the exercise's
/// **same category** first and **other exercises** below, radio rows and
/// Cancel / Swap. The same sheet adds an exercise for today (ROUT-8). The
/// editor's multi-select picker (ROUT-3) is not wireframed: the same sheet
/// with category chips (as in Exercises) and several rows selectable.
/// Exercises in [exclude] are left out (A22). Sprint 3 (CARDIO-12): the
/// visible cardio activities follow in a "Cardio" group. Resolves to the
/// chosen ids, or `null` on Cancel.
Future<List<String>?> showExercisePicker({
  required BuildContext context,
  required String title,
  required String confirmLabel,
  String? note,
  Set<String> exclude = const {},
  bool multiple = false,
  ExerciseSummary? swapping,
}) => showModalBottomSheet<List<String>>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => ExercisePickerSheet(
    title: title,
    confirmLabel: confirmLabel,
    note: note,
    exclude: exclude,
    multiple: multiple,
    swapping: swapping,
  ),
);

class ExercisePickerSheet extends ConsumerStatefulWidget {
  const ExercisePickerSheet({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.note,
    required this.exclude,
    required this.multiple,
    required this.swapping,
  });

  final String title;
  final String confirmLabel;
  final String? note;
  final Set<String> exclude;
  final bool multiple;

  /// The exercise being swapped: its category's exercises come first.
  final ExerciseSummary? swapping;

  @override
  ConsumerState<ExercisePickerSheet> createState() =>
      _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends ConsumerState<ExercisePickerSheet> {
  final _query = TextEditingController();
  final _selected = <String>[];
  String? _categoryId;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _toggle(String id) => setState(() {
    if (_selected.contains(id)) {
      _selected.remove(id);
    } else {
      if (!widget.multiple) _selected.clear();
      _selected.add(id);
    }
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final media = MediaQuery.of(context);
    final all = [
      for (final s
          in ref.watch(visibleSummariesProvider) ?? const <ExerciseSummary>[])
        if (!widget.exclude.contains(s.exercise.id)) s,
    ];
    // CARDIO-12: cardio activities in a group of their own, after the
    // exercises. They have no category, so a category chip hides them.
    final cardioAll = [
      for (final s
          in ref.watch(visibleCardioProvider) ?? const <ExerciseSummary>[])
        if (!widget.exclude.contains(s.exercise.id)) s,
    ];
    final categories = <String, Category>{
      for (final s in all)
        if (s.category != null) s.category!.id: s.category!,
    }.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    final categoryId = widget.multiple ? _categoryId : null;
    final shown = filterExercises(
      all,
      query: _query.text,
      categoryId: categoryId,
    );
    final cardio = categoryId != null
        ? const <ExerciseSummary>[]
        : filterExercises(cardioAll, query: _query.text, categoryId: null);
    final today = LocalDate.fromDateTime(ref.watch(clockProvider).now());
    final sameCategory = widget.swapping?.category;
    final same = sameCategory == null
        ? const <ExerciseSummary>[]
        : [
            for (final s in shown)
              if (s.category?.id == sameCategory.id) s,
          ];
    final others = [
      for (final s in shown)
        if (!same.contains(s)) s,
    ];

    Widget row(ExerciseSummary s) => _PickRow(
      summary: s,
      meta: _meta(s, today),
      selected: _selected.contains(s.exercise.id),
      multiple: widget.multiple,
      onTap: () => _toggle(s.exercise.id),
    );

    Widget label(String value, double top) => Padding(
      padding: EdgeInsets.fromLTRB(2, top, 0, AppSpace.xxs),
      child: Text(value.toUpperCase(), style: text.sectionLabel),
    );

    // Built on demand (ListView.builder): the list can hold every
    // exercise the user has.
    final rows = <Widget Function()>[
      if (all.isEmpty && cardioAll.isEmpty)
        () => Padding(
          padding: const EdgeInsets.only(top: AppSpace.lg),
          child: Text(Strings.pickNoneLeft, style: text.inlineMuted),
        )
      else if (shown.isEmpty && cardio.isEmpty)
        () => Padding(
          padding: const EdgeInsets.only(top: AppSpace.lg),
          child: Text(Strings.exercisesNoMatch, style: text.inlineMuted),
        ),
      if (same.isNotEmpty) ...[
        () => label(Strings.sameCategory(sameCategory!.name), 14),
        for (final s in same) () => row(s),
      ],
      if (others.isNotEmpty) ...[
        if (widget.swapping != null)
          () => label(Strings.otherExercises, same.isEmpty ? 14 : 18)
        else if (cardio.isNotEmpty)
          () => label(Strings.pickExercises, 14)
        else
          () => const SizedBox(height: AppSpace.xs),
        for (final s in others) () => row(s),
      ],
      if (cardio.isNotEmpty) ...[
        () =>
            label(Strings.pickCardio, same.isEmpty && others.isEmpty ? 14 : 18),
        for (final s in cardio) () => row(s),
      ],
    ];

    final count = _selected.length;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        height: AppSize.pickerSheetHeight,
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          border: Border(top: BorderSide(color: t.line)),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpace.screen,
          14 + AppSize.border,
          AppSpace.screen,
          AppSpace.xxl + media.padding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: t.lineStrong,
                  borderRadius: BorderRadius.circular(AppRadius.handle),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            Semantics(
              header: true,
              child: Text(
                widget.title,
                style: text.detailTitle.copyWith(letterSpacing: 0),
              ),
            ),
            if (widget.note != null) ...[
              const SizedBox(height: AppSpace.xxs),
              Text(widget.note!, style: text.secondary),
            ],
            const SizedBox(height: 14),
            SearchField(
              controller: _query,
              sunken: true,
              placeholder: Strings.searchExercises,
              semanticLabel: Strings.searchExercises,
              leading: AppIcon(
                AppIcons.search,
                size: AppSize.iconSmall,
                color: t.muted,
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.multiple && categories.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(top: AppSpace.md),
                child: Row(
                  children: [
                    PillChip(
                      label: Strings.filterAll,
                      selected: categoryId == null,
                      onPressed: () => setState(() => _categoryId = null),
                    ),
                    for (final c in categories) ...[
                      const SizedBox(width: AppSpace.xs),
                      PillChip(
                        label: c.name,
                        selected: c.id == categoryId,
                        onPressed: () => setState(() => _categoryId = c.id),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: AppSpace.xxs),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: rows.length,
                itemBuilder: (_, i) => rows[i](),
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Row(
              children: [
                Expanded(
                  child: AppButton.secondary(
                    label: Strings.cancel,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: AppButton.primary(
                    label: widget.multiple && count > 0
                        ? Strings.pickCount(count)
                        : widget.confirmLabel,
                    onPressed: count == 0
                        ? null
                        : () => Navigator.of(context).pop(List.of(_selected)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// `{category} · last {relative}` or `{category} · never logged`
/// (wireframe 35).
String _meta(ExerciseSummary s, LocalDate today) {
  final last = s.lastCompleted;
  return [
    ?s.category?.name,
    if (last == null)
      Strings.neverLogged
    else
      Strings.lastAgo(formatRelativeAge(relativeAge(last.localDate, today))),
  ].join(Strings.metaSeparator);
}

/// A selectable row (wireframe 35): 24 dp ring with a 12 dp accent dot,
/// name and meta, a hairline below.
class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.summary,
    required this.meta,
    required this.selected,
    required this.multiple,
    required this.onTap,
  });

  final ExerciseSummary summary;
  final String meta;
  final bool selected;
  final bool multiple;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    // One node per row with the name and meta as its label (rows built in
    // the list's cache area keep it too).
    return MergeSemantics(
      child: Semantics(
        button: true,
        checked: multiple ? selected : null,
        selected: multiple ? null : selected,
        inMutuallyExclusiveGroup: !multiple,
        onTap: onTap,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.xxs),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: t.hairline)),
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? t.accentText : t.lineStrong,
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: selected
                      ? Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: t.accentText,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(summary.exercise.name, style: text.rowTitle),
                        const SizedBox(height: 2),
                        Text(meta, style: text.secondary),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
