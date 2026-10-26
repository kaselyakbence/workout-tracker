import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/relative_time.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/cardio.dart';
import '../../domain/exercise_filter.dart';
import '../../domain/exercise_settings.dart';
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
/// Cancel / Swap. The same sheet adds an exercise for today (ROUT-8).
/// Exercises in [exclude] are left out (A22). Sprint 3 (CARDIO-12): the
/// visible cardio activities follow in a "Cardio" group. The editor's
/// multi-select picker (ROUT-3, wireframes 55, 56) is a 740 dp sheet with
/// All, the built-in Cardio chip and the category chips (FIX-30), square
/// checkboxes and each row's last top set or duration. Resolves to the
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
  PickerFilter _filter = PickerFilter.all;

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
    final multiple = widget.multiple;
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
    final groups = pickerGroups(
      all,
      cardioAll,
      filter: multiple ? _filter : PickerFilter.all,
      query: _query.text,
    );
    final shown = groups.exercises;
    final cardio = groups.cardio;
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

    final numbers = ref.watch(numberFormatterProvider);
    final settings = ref.watch(currentSettingsProvider);
    Widget row(ExerciseSummary s) => _PickRow(
      summary: s,
      meta: multiple
          ? _lastMeta(
              s,
              (top) => numbers.topSet(
                top.reps,
                top.weightKg,
                s.exercise.effectiveWeightUnit(settings),
              ),
            )
          : _meta(s, today),
      selected: _selected.contains(s.exercise.id),
      multiple: multiple,
      onTap: () => _toggle(s.exercise.id),
    );

    Widget label(String value, double top) => Padding(
      padding: EdgeInsets.fromLTRB(2, top, 0, AppSpace.xxs),
      child: Text(value.toUpperCase(), style: text.sectionLabel),
    );

    // Wireframe 56 (multi-select): the first label 12 under the chips, the
    // second 18. Wireframe 35: 14 and 18.
    final firstTop = multiple ? 12.0 : 14.0;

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
        () => label(Strings.sameCategory(sameCategory!.name), firstTop),
        for (final s in same) () => row(s),
      ],
      if (others.isNotEmpty) ...[
        if (widget.swapping != null)
          () => label(Strings.otherExercises, same.isEmpty ? firstTop : 18)
        else if (cardio.isNotEmpty)
          () => label(Strings.pickExercises, firstTop)
        // Wireframe 55: a filtered multi-select list has no label or gap.
        else if (!multiple)
          () => const SizedBox(height: AppSpace.xs),
        for (final s in others) () => row(s),
      ],
      if (cardio.isNotEmpty) ...[
        // The group labels only when both groups show (FIX-30b).
        if (!multiple || others.isNotEmpty)
          () => label(
            Strings.pickCardio,
            same.isEmpty && others.isEmpty ? firstTop : 18,
          ),
        for (final s in cardio) () => row(s),
      ],
    ];

    final count = _selected.length;
    // Wireframes 55, 56: the chip row runs to the screen's right edge
    // (margin-right -20), so the other children pad on the right instead
    // of the sheet.
    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.only(right: AppSpace.screen),
      child: child,
    );
    final showChips =
        multiple && (categories.isNotEmpty || cardioAll.isNotEmpty);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        height: multiple
            ? AppSize.pickerMultiSheetHeight
            : AppSize.pickerSheetHeight,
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
          0,
          AppSpace.xxl + media.padding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            padded(
              Column(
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
                    placeholder: multiple
                        ? Strings.pickSearch
                        : Strings.searchExercises,
                    semanticLabel: Strings.searchExercises,
                    leading: AppIcon(
                      AppIcons.search,
                      size: AppSize.iconSmall,
                      color: t.muted,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            if (showChips)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(
                  top: AppSpace.md,
                  right: AppSpace.screen,
                ),
                child: Row(
                  children: [
                    _chip(Strings.filterAll, PickerFilter.all),
                    // FIX-30a: the built-in Cardio chip, after All.
                    if (cardioAll.isNotEmpty) ...[
                      const SizedBox(width: AppSpace.xs),
                      _chip(
                        Strings.pickCardio,
                        PickerFilter.cardio,
                        icon: AppIcons.pulse,
                      ),
                    ],
                    for (final c in categories) ...[
                      const SizedBox(width: AppSpace.xs),
                      _chip(c.name, PickerFilter.category(c.id)),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: AppSpace.xxs),
            Expanded(
              child: padded(
                ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: rows.length,
                  itemBuilder: (_, i) => rows[i](),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.md),
            padded(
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
                      label: multiple && count > 0
                          ? Strings.pickCount(count)
                          : widget.confirmLabel,
                      onPressed: count == 0
                          ? null
                          : () => Navigator.of(context).pop(List.of(_selected)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A chip of the multi-select picker (wireframes 55, 56: `lineStrong`
  /// outline, w500; selected = accent fill, w700).
  Widget _chip(String label, PickerFilter filter, {AppIconData? icon}) =>
      PillChip(
        label: label,
        icon: icon,
        variant: PillChipVariant.toggle,
        selected: _filter == filter,
        onPressed: () => setState(() => _filter = filter),
      );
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

/// The multi-select picker's line (wireframes 55, 56): `{category} · last
/// {top set}`, a cardio activity's `Cardio · last {duration}`, or `never
/// logged` in place of the last one.
String _lastMeta(ExerciseSummary s, String Function(SetData) top) {
  if (s.exercise.type == ExerciseType.cardio) {
    final last = s.lastDurationSeconds;
    return [
      Strings.pickCardio,
      if (last == null)
        Strings.neverLogged
      else
        Strings.lastDuration(CardioDuration.format(last)),
    ].join(Strings.metaSeparator);
  }
  final last = s.topSet;
  return [
    ?s.category?.name,
    if (last == null) Strings.neverLogged else Strings.lastTop(top(last)),
  ].join(Strings.metaSeparator);
}

/// A selectable row: name and meta with a hairline below (wireframes 35,
/// 55). Single choice: a 24 dp ring with a 12 dp accent dot (35). Several:
/// a 24 dp square checkbox, accent-filled with a tick when chosen (55).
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
                if (multiple) _Checkbox(checked: selected) else _radio(t),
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

  Widget _radio(AppTokens t) => Container(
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
  );
}

/// Wireframes 55, 56: a 24 dp square (radius 7) with a 2 dp `lineDashed`
/// outline; checked, an accent fill with a 14 dp tick in `onAccent`.
class _Checkbox extends StatelessWidget {
  const _Checkbox({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: AppSize.checkbox,
      height: AppSize.checkbox,
      decoration: BoxDecoration(
        color: checked ? t.accent : null,
        borderRadius: BorderRadius.circular(AppRadius.checkbox),
        border: checked ? null : Border.all(color: t.lineDashed, width: 2),
      ),
      alignment: Alignment.center,
      child: checked
          ? AppIcon(
              AppIcons.tick,
              size: AppSize.checkboxTick,
              color: t.onAccent,
            )
          : null,
    );
  }
}
