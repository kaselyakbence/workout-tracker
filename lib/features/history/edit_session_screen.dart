import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_scaffold.dart';
import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/models/models.dart';
import '../../domain/session_edit.dart';
import '../../domain/typed_time.dart';
import '../../domain/unusual_values.dart';
import '../../domain/validation/number_input.dart';
import '../../shared/discard_changes.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/dashed_button.dart';
import '../../shared/widgets/date_time_chips.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/set_number_field.dart';
import '../../shared/widgets/set_row.dart';
import '../../shared/widgets/typed_time_dialog.dart';
import '../../shared/widgets/warning_line.dart';
import '../cardio/edit_cardio_session.dart';
import '../warnings/unusual_warnings.dart';

/// Edit session (wireframe 25, PRODUCT_SPEC HIST-2 to HIST-6): the date and
/// time, one editable row per set, "+ Add set", Save changes and Delete
/// session. Nothing is written until Save; the close button and Back ask
/// before discarding changes.
class EditSessionScreen extends ConsumerStatefulWidget {
  const EditSessionScreen({super.key, required this.entryId});

  final String entryId;

  @override
  ConsumerState<EditSessionScreen> createState() => _EditSessionScreenState();
}

/// One set row's controllers. [id] keeps fields attached to their row when
/// another row is removed.
class _Row {
  _Row(this.id, SessionSetInput input)
    : reps = TextEditingController(text: input.reps),
      weight = TextEditingController(text: input.weight),
      original = input.original,
      originalWeight = input.originalWeight;

  final int id;
  final TextEditingController reps;
  final TextEditingController weight;
  final SetData? original;
  final String? originalWeight;

  SessionSetInput get input => SessionSetInput(
    reps: reps.text,
    weight: weight.text,
    original: original,
    originalWeight: originalWeight,
  );

  void dispose() {
    reps.dispose();
    weight.dispose();
  }
}

class _EditSessionScreenState extends ConsumerState<EditSessionScreen> {
  EntryDetail? _entry;
  bool _loaded = false;
  late WeightUnit _unit;
  late ZonedInstant _at;
  late List<SessionSetInput> _initialRows;
  final _rows = <_Row>[];
  var _nextId = 0;

  /// Per-row errors from the last Save, by row id; cleared on typing.
  final _errors = <int, SetInputErrors>{};
  bool _busy = false;

  /// Set once saved or deleted, so leaving doesn't ask about changes.
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entry = await ref.read(entryRepositoryProvider).byId(widget.entryId);
    if (!mounted) return;
    final numbers = ref.read(numberFormatterProvider);
    // UNIT-11: fields in the exercise's own unit.
    final settings = ref.read(currentSettingsProvider);
    _unit =
        entry?.exercise.effectiveWeightUnit(settings) ?? settings.weightUnit;
    setState(() {
      _loaded = true;
      if (entry == null || entry.entry.isDraft) return;
      _entry = entry;
      _at = entry.entry.performedAt;
      _initialRows = [
        for (final s in entry.setData)
          SessionSetInput(
            // A time set's hold reads as m:ss (TIME-4 (sprint 8)).
            reps: s.durationSeconds == null
                ? '${s.reps}'
                : formatHold(s.durationSeconds!),
            weight: s.weightKg == null
                ? ''
                : numbers.weight(s.weightKg!, _unit),
            original: s,
            originalWeight: s.weightKg == null
                ? null
                : numbers.weight(s.weightKg!, _unit),
          ),
      ];
      for (final r in _initialRows) {
        _rows.add(_Row(_nextId++, r));
      }
    });
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  List<SessionSetInput> get _inputs => [for (final r in _rows) r.input];

  bool get _dirty =>
      _entry != null &&
      !_done &&
      SessionEdit.isDirty(
        initialAt: _entry!.entry.performedAt,
        at: _at,
        initialRows: _initialRows,
        rows: _inputs,
      );

  // ---- editing ----

  void _changed(_Row row) {
    // Rebuild for the dirty state; a corrected row loses its error.
    setState(() => _errors.remove(row.id));
  }

  void _addRow() =>
      setState(() => _rows.add(_Row(_nextId++, SessionEdit.newRow(_inputs))));

  void _removeRow(_Row row) {
    setState(() {
      _rows.remove(row);
      _errors.remove(row.id);
    });
    // Dispose after the frame that removes its fields.
    WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
  }

  Future<void> _pickDate() async {
    final at = await pickEntryDate(context, ref, _at);
    if (at != null && mounted) setState(() => _at = at);
  }

  Future<void> _pickTime() async {
    final at = await pickEntryTime(context, ref, _at);
    if (at != null && mounted) setState(() => _at = at);
  }

  // ---- actions ----

  Future<void> _save() async {
    final entry = _entry!;
    final result = SessionEdit.validate(_inputs, entry.exercise, _unit);
    if (result.noSets) {
      showAppSnack(context, Strings.sessionNeedsSet);
      return;
    }
    if (!result.isValid) {
      setState(() {
        _errors.clear();
        for (var i = 0; i < _rows.length; i++) {
          final e = result.rowErrors[i];
          if (e.reps != null || e.weight != null) _errors[_rows[i].id] = e;
        }
      });
      showAppSnack(context, Strings.fixSetErrors);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(entryRepositoryProvider)
          .updateFinished(
            entry.entry.id,
            performedAt: _at,
            notes: entry.entry.notes,
            sets: result.sets!,
          );
      if (!mounted) return;
      setState(() => _done = true);
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final entry = _entry!;
    final date = ref
        .read(dateFormatterProvider)
        .entryDate(entry.entry.performedAt.localDate);
    final ok = await showConfirmDialog(
      context: context,
      title: Strings.deleteSessionTitle,
      message: Strings.deleteSessionBody(
        entry.exercise.name,
        date,
        entry.sets.length,
      ),
      cancelLabel: Strings.cancel,
      confirmLabel: Strings.delete,
      confirmKind: AppButtonKind.dangerConfirm,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(entryRepositoryProvider).deleteEntry(entry.entry.id);
      if (!mounted) return;
      setState(() => _done = true);
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Back or close with unsaved changes (HIST-5).
  Future<void> _confirmDiscard() async {
    final discard = await confirmDiscardChanges(context);
    if (!discard || !mounted) return;
    setState(() => _done = true);
    Navigator.of(context).pop();
  }

  // ---- unusual values (WARN-8) ----

  /// The first unusual row against the exercise's other finished sessions
  /// (this one left out, WARN-4), or `null`.
  ///
  /// It checks what the exercise checks first (WARN-5): the weight, the
  /// reps (Reps only) or the time (timed).
  ({int index, UnusualWarning warning})? _warning(EntryDetail entry) {
    final kind = UnusualValues.kindsFor(entry.exercise).first;
    final reference = ref
        .watch(
          unusualReferenceProvider((
            exerciseId: entry.exercise.id,
            excludeEntryId: entry.entry.id,
          )),
        )
        .value?[kind];
    return UnusualValues.firstUnusual(
      SessionEdit.warnValues(_inputs, kind, _unit),
      reference,
      kind,
    );
  }

  /// A time set's hold, typed in the shared pop-up (POP-1, TIME-4 (sprint
  /// 8)).
  Future<void> _typeHold(_Row row) async {
    final seconds = await showTypedTimeDialog(
      context: context,
      title: Strings.fieldTime,
      note: Strings.holdEditNote,
      initialSeconds: SessionEdit.holdSeconds(row.reps.text) ?? 0,
      kind: TypedTimeKind.goal,
    );
    if (seconds == null || !mounted) return;
    row.reps.text = formatHold(seconds);
    _changed(row);
  }

  // ---- UI ----

  @override
  Widget build(BuildContext context) {
    final entry = _entry;
    // A cardio session has its own form (CARDIO-8).
    if (entry != null && entry.cardio != null) {
      return EditCardioSessionForm(entry: entry);
    }
    final warning = entry == null ? null : _warning(entry);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: AppScaffold(
        title: Strings.titleEditSession,
        leading: AppBarLeading.close,
        leadingSemanticLabel: Strings.closeWithoutSaving,
        onLeadingPressed: () => Navigator.of(context).maybePop(),
        detailTitle: true,
        bottomBar: entry == null
            ? null
            : BottomActionBar(
                children: [
                  AppButton(
                    kind: warning == null
                        ? AppButtonKind.primary
                        : AppButtonKind.warning,
                    label: warning == null
                        ? Strings.saveChanges
                        : Strings.saveAnyway,
                    onPressed: _busy ? null : _save,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  AppButton(
                    kind: AppButtonKind.danger,
                    label: Strings.deleteSession,
                    compact: true,
                    onPressed: _busy ? null : _delete,
                  ),
                ],
              ),
        body: !_loaded || entry == null
            ? const SizedBox.shrink()
            : _buildForm(context, entry, warning),
      ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    EntryDetail entry,
    ({int index, UnusualWarning warning})? warning,
  ) {
    final text = context.text;
    final dates = ref.watch(dateFormatterProvider);
    final hasWeight = entry.exercise.useWeight;
    final timed = entry.exercise.isTimed;
    final dateText = dates.shortDate(_at.localDate);
    final timeText = dates.time(
      _at,
      force24h: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        0,
        AppSpace.screen,
        AppSpace.screen,
      ),
      children: [
        Text(entry.exercise.name, style: text.tileTitle),
        const SizedBox(height: AppSpace.md),
        DateTimeChips(
          date: dateText,
          time: timeText,
          dateSemanticLabel: Strings.dateChip(dateText),
          timeSemanticLabel: Strings.timeChip(timeText),
          onPickDate: _pickDate,
          onPickTime: _pickTime,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 6),
          child: ExcludeSemantics(
            child: Row(
              children: [
                const SizedBox(width: 24),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    timed ? Strings.columnTime : Strings.columnReps,
                    style: text.sectionLabel,
                  ),
                ),
                if (hasWeight) ...[
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      Strings.columnWeight(_unit),
                      style: text.sectionLabel,
                    ),
                  ),
                ],
                const SizedBox(width: AppSpace.sm),
                const SizedBox(width: AppSize.iconButton),
              ],
            ),
          ),
        ),
        for (var i = 0; i < _rows.length; i++)
          _SetEditRow(
            key: ValueKey(_rows[i].id),
            number: i + 1,
            row: _rows[i],
            hasWeight: hasWeight,
            onTapHold: timed ? () => _typeHold(_rows[i]) : null,
            errors: _errors[_rows[i].id],
            warned: warning?.index == i,
            onChanged: () => _changed(_rows[i]),
            onRemove: () => _removeRow(_rows[i]),
          ),
        // Board 119: a hairline closes the rows, then the line (4 + 12
        // below it) names the first unusual set.
        if (warning != null)
          Container(
            padding: const EdgeInsets.only(top: AppSpace.xxs + AppSpace.md),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.tokens.divider)),
            ),
            child: WarningLine(
              unusualMessage(
                warning.warning,
                UnusualValues.kindsFor(entry.exercise).first,
                numbers: ref.watch(numberFormatterProvider),
                unit: _unit,
                setNumber: warning.index + 1,
              ),
            ),
          ),
        const SizedBox(height: AppSpace.sm),
        DashedButton(label: Strings.addSetRow, onPressed: _addRow),
      ],
    );
  }
}

/// One editable set (wireframe 25): badge, reps and weight fields, X;
/// 60 high with a hairline above, and inline errors below.
class _SetEditRow extends StatelessWidget {
  const _SetEditRow({
    super.key,
    required this.number,
    required this.row,
    required this.hasWeight,
    required this.errors,
    required this.onChanged,
    required this.onRemove,
    this.warned = false,
    this.onTapHold,
  });

  final int number;
  final _Row row;
  final bool hasWeight;

  /// A timed exercise's row: the first field holds the time and opens the
  /// typed-time pop-up (TIME-4 (sprint 8)).
  final VoidCallback? onTapHold;
  final SetInputErrors? errors;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  /// This row holds the first unusual value (WARN-8): its weight field (or
  /// reps, Reps only) is outlined in coral.
  final bool warned;

  String _message(SetInputErrors e) {
    if (onTapHold != null && e.reps != null) return Strings.needOneSecond;
    if (e.reps == NumberInputError.tooSmall) return Strings.needOneRep;
    return Strings.numberError((e.reps ?? e.weight)!);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final e = errors;
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Row(
              children: [
                SetNumberBadge(number: number),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: SetNumberField(
                    controller: row.reps,
                    semanticLabel: onTapHold == null
                        ? Strings.repsForSet(number)
                        : Strings.timeForSet(number),
                    decimal: false,
                    onTap: onTapHold,
                    hasError: e?.reps != null,
                    warned: warned && (onTapHold != null || !hasWeight),
                    onChanged: (_) => onChanged(),
                  ),
                ),
                if (hasWeight) ...[
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: SetNumberField(
                      controller: row.weight,
                      semanticLabel: Strings.weightForSet(number),
                      decimal: true,
                      hasError: e?.weight != null,
                      warned: warned && onTapHold == null,
                      onChanged: (_) => onChanged(),
                    ),
                  ),
                ],
                const SizedBox(width: AppSpace.sm),
                IconSquareButton(
                  icon: AppIcons.close,
                  iconSize: 16,
                  color: t.muted,
                  semanticLabel: Strings.deleteSet(number),
                  onPressed: onRemove,
                ),
              ],
            ),
          ),
          if (e != null)
            Padding(
              padding: const EdgeInsets.only(
                left: 24 + AppSpace.sm,
                bottom: AppSpace.xs,
              ),
              child: Text(
                _message(e),
                style: context.text.hint.copyWith(color: t.dangerText),
              ),
            ),
        ],
      ),
    );
  }
}
