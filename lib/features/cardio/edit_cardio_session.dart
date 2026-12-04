import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_scaffold.dart';
import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/cardio.dart';
import '../../domain/cardio_intervals.dart';
import '../../domain/models/models.dart';
import '../../domain/typed_time.dart';
import '../../domain/unusual_values.dart';
import '../../shared/cardio_text.dart';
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
import '../warnings/unusual_warnings.dart';

/// One interval row of the form: its duration and a controller per
/// interval column.
final class _Row {
  _Row(this.key, int seconds, this.initialSeconds)
    : _seconds = seconds,
      duration = TextEditingController(text: CardioDuration.format(seconds));

  final int key;
  int _seconds;
  int get seconds => _seconds;
  set seconds(int value) {
    _seconds = value;
    duration.text = CardioDuration.format(value);
  }

  /// The duration cell's text (read-only; set through the pop-up).
  final TextEditingController duration;

  /// What it opened with (`null` for a row added in this edit).
  final int? initialSeconds;
  final controllers = <String, TextEditingController>{};
  final initial = <String, String>{};
  final stored = <String, double>{};

  void dispose() {
    duration.dispose();
    for (final c in controllers.values) {
      c.dispose();
    }
  }
}

/// Edit session for a cardio entry (board 162, INT-9, CARDIO-8): the date
/// and time chips, the intervals as rows (Duration and each per-interval
/// field, × to remove), + Add interval, the WHOLE SESSION group, Save
/// changes and Delete session. A session saved before intervals edits as
/// one interval (INT-12). The total is checked (WARN-8). Nothing is
/// written until Save; leaving with changes asks first (HIST-5).
class EditCardioSessionForm extends ConsumerStatefulWidget {
  const EditCardioSessionForm({super.key, required this.entry});

  final EntryDetail entry;

  @override
  ConsumerState<EditCardioSessionForm> createState() =>
      _EditCardioSessionFormState();
}

class _EditCardioSessionFormState extends ConsumerState<EditCardioSessionForm> {
  late ZonedInstant _at = widget.entry.entry.performedAt;
  late final List<CardioField> _columns;
  late final List<CardioField> _sessionFields;
  final _rows = <_Row>[];
  var _nextKey = 0;
  var _removed = false;
  final _session = <String, TextEditingController>{};
  final _sessionInitial = <String, String>{};
  late final Map<String, double> _sessionStored;
  CardioIntervalEditResult? _errors;
  bool _busy = false;
  bool _done = false;

  CardioData get _data => widget.entry.cardio!;
  List<CardioField> get _fields => widget.entry.cardioFields;

  @override
  void initState() {
    super.initState();
    final cardio = ref.read(cardioTextProvider);
    _columns = CardioSessionEdit.intervalFields(_fields, _data);
    _sessionFields = CardioSessionEdit.sessionFields(_fields, _data);
    for (final i in CardioSummary.intervalsOf(_data, _fields)) {
      final row = _Row(_nextKey++, i.durationSeconds, i.durationSeconds);
      for (final f in _columns) {
        final v = i.values[f.id];
        final text = v == null ? '' : cardio.number(f, v);
        row.initial[f.id] = text;
        if (v != null) row.stored[f.id] = v;
        row.controllers[f.id] = TextEditingController(text: text);
      }
      _rows.add(row);
    }
    _sessionStored = CardioSummary.sessionValuesOf(_data, _fields);
    for (final f in _sessionFields) {
      final v = _sessionStored[f.id];
      final text = v == null ? '' : cardio.number(f, v);
      _sessionInitial[f.id] = text;
      _session[f.id] = TextEditingController(text: text);
    }
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    for (final c in _session.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _dirty =>
      !_done &&
      (_at != widget.entry.entry.performedAt ||
          _removed ||
          _rows.any(
            (r) =>
                r.initialSeconds != r.seconds ||
                r.controllers.entries.any(
                  (e) => e.value.text.trim() != (r.initial[e.key] ?? ''),
                ),
          ) ||
          _session.entries.any(
            (e) => e.value.text.trim() != _sessionInitial[e.key]!.trim(),
          ));

  void _changed() => setState(() => _errors = null);

  Future<void> _pickDate() async {
    final at = await pickEntryDate(context, ref, _at);
    if (at != null && mounted) setState(() => _at = at);
  }

  Future<void> _pickTime() async {
    final at = await pickEntryTime(context, ref, _at);
    if (at != null && mounted) setState(() => _at = at);
  }

  /// A row's duration through the pop-up (POP-5), as the Log's card.
  Future<void> _typeDuration(_Row row) async {
    final seconds = await showTypedTimeDialog(
      context: context,
      title: Strings.fieldDuration,
      note: Strings.durationNote,
      initialSeconds: row.seconds,
      kind: TypedTimeKind.duration,
    );
    if (seconds == null || !mounted) return;
    row.seconds = seconds;
    _changed();
  }

  /// + Add interval: a copy of the last row's values (as the Log's
  /// prefill, INT-3), or an empty minute.
  void _addRow() {
    final last = _rows.isEmpty ? null : _rows.last;
    final row = _Row(_nextKey++, last?.seconds ?? 60, null);
    for (final f in _columns) {
      row.controllers[f.id] = TextEditingController(
        text: last?.controllers[f.id]!.text.trim() ?? '',
      );
    }
    setState(() {
      _rows.add(row);
      _errors = null;
    });
  }

  void _removeRow(_Row row) {
    setState(() {
      _rows.remove(row);
      _removed = true;
      _errors = null;
    });
    row.dispose();
  }

  CardioIntervalEditResult _validate() => CardioSessionEdit.validate(
    intervals: [
      for (final r in _rows)
        (
          seconds: r.seconds,
          fields: [
            for (final f in _columns)
              (
                field: f,
                text: r.controllers[f.id]!.text,
                initialText: r.initial[f.id] ?? '',
                stored: r.stored[f.id],
              ),
          ],
        ),
    ],
    session: [
      for (final f in _sessionFields)
        (
          field: f,
          text: _session[f.id]!.text,
          initialText: _sessionInitial[f.id]!,
          stored: _sessionStored[f.id],
        ),
    ],
    distanceUnit: ref.read(currentSettingsProvider).distanceUnit,
  );

  Future<void> _save() async {
    final result = _validate();
    final data = result.data;
    if (data == null) {
      setState(() => _errors = result);
      showAppSnack(
        context,
        result.noIntervals ? Strings.needOneInterval : Strings.fixSetErrors,
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(entryRepositoryProvider)
          .updateFinishedCardio(
            widget.entry.entry.id,
            performedAt: _at,
            notes: widget.entry.entry.notes,
            data: data,
          );
      if (!mounted) return;
      setState(() => _done = true);
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final entry = widget.entry;
    final date = ref
        .read(dateFormatterProvider)
        .entryDate(entry.entry.performedAt.localDate);
    final ok = await showConfirmDialog(
      context: context,
      title: Strings.deleteSessionTitle,
      message: Strings.deleteCardioSessionBody(entry.exercise.name, date),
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

  Future<void> _confirmDiscard() async {
    final discard = await confirmDiscardChanges(context);
    if (!discard || !mounted) return;
    setState(() => _done = true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final dates = ref.watch(dateFormatterProvider);
    final cardio = ref.watch(cardioTextProvider);
    final dateText = dates.shortDate(_at.localDate);
    final timeText = dates.time(
      _at,
      force24h: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    // WARN-8: the total against the activity's other sessions.
    final reference = ref
        .watch(
          unusualReferenceProvider((
            exerciseId: widget.entry.exercise.id,
            excludeEntryId: widget.entry.entry.id,
          )),
        )
        .value?[UnusualKind.duration];
    final total = _rows.fold(0, (s, r) => s + r.seconds);
    final warning = _rows.isEmpty
        ? null
        : UnusualValues.check(
            total.toDouble(),
            reference,
            UnusualKind.duration,
          );
    final errors = _errors;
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
        bottomBar: BottomActionBar(
          children: [
            AppButton(
              kind: warning == null
                  ? AppButtonKind.primary
                  : AppButtonKind.warning,
              label: warning == null ? Strings.saveChanges : Strings.saveAnyway,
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
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            0,
            AppSpace.screen,
            AppSpace.screen,
          ),
          children: [
            Text(widget.entry.exercise.name, style: text.tileTitle),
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
                    const SizedBox(width: _gap),
                    Expanded(
                      child: Text(
                        Strings.fieldDuration.toUpperCase(),
                        style: text.sectionLabel,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    for (final f in _columns) ...[
                      const SizedBox(width: _gap),
                      Expanded(
                        child: Text(
                          cardio.name(f).toUpperCase(),
                          style: text.sectionLabel,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    const SizedBox(width: _gap),
                    const SizedBox(width: AppSize.iconButton),
                  ],
                ),
              ),
            ),
            for (var i = 0; i < _rows.length; i++)
              _IntervalEditRow(
                key: ValueKey(_rows[i].key),
                number: i + 1,
                row: _rows[i],
                columns: _columns,
                durationError: errors?.durationErrors[i] != null,
                valueErrors: errors?.valueErrors[i] ?? const {},
                onTapDuration: () => _typeDuration(_rows[i]),
                onChanged: _changed,
                onRemove: () => _removeRow(_rows[i]),
              ),
            if (warning != null)
              Container(
                padding: const EdgeInsets.only(top: AppSpace.xxs + AppSpace.md),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: t.divider)),
                ),
                child: WarningLine(
                  unusualMessage(
                    warning,
                    UnusualKind.duration,
                    numbers: ref.watch(numberFormatterProvider),
                    unit: ref.watch(currentSettingsProvider).weightUnit,
                    cardioTotal: true,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            DashedButton(label: Strings.addIntervalRow, onPressed: _addRow),
            if (_sessionFields.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: 20, bottom: 6),
                child: Semantics(
                  header: true,
                  child: Text(
                    Strings.wholeSessionCaps,
                    style: text.sectionLabel,
                  ),
                ),
              ),
              for (var i = 0; i < _sessionFields.length; i += 2) ...[
                if (i > 0) const SizedBox(height: AppSpace.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _sessionField(_sessionFields[i])),
                    const SizedBox(width: _gap),
                    Expanded(
                      child: i + 1 < _sessionFields.length
                          ? _sessionField(_sessionFields[i + 1])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _sessionField(CardioField f) {
    final text = context.text;
    final t = context.tokens;
    final cardio = ref.watch(cardioTextProvider);
    final error = _errors?.sessionErrors[f.id];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: Text(cardio.label(f), style: text.hint)),
        const SizedBox(height: 6),
        SetNumberField(
          controller: _session[f.id]!,
          semanticLabel: cardio.label(f),
          decimal: !CardioLog.isWholeNumber(f),
          hasError: error != null,
          onChanged: (_) => _changed(),
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(
            Strings.numberError(error),
            style: text.hint.copyWith(color: t.dangerText),
          ),
        ],
      ],
    );
  }
}

/// The gap between the row's cells (board 162).
const _gap = 10.0;

/// One interval row (board 162): the 24 dp number, the duration (tap: the
/// typed-time pop-up), a field per column and the × (44 dp), at least
/// 60 high with a hairline above.
class _IntervalEditRow extends ConsumerWidget {
  const _IntervalEditRow({
    super.key,
    required this.number,
    required this.row,
    required this.columns,
    required this.durationError,
    required this.valueErrors,
    required this.onTapDuration,
    required this.onChanged,
    required this.onRemove,
  });

  final int number;
  final _Row row;
  final List<CardioField> columns;
  final bool durationError;
  final Map<String, Object> valueErrors;
  final VoidCallback onTapDuration;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final cardio = ref.watch(cardioTextProvider);
    return Container(
      constraints: const BoxConstraints(minHeight: 60 + AppSize.border),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.divider)),
      ),
      child: Row(
        children: [
          SetNumberBadge(number: number),
          const SizedBox(width: _gap),
          Expanded(
            child: SetNumberField(
              controller: row.duration,
              semanticLabel: Strings.intervalDurationField(number),
              decimal: false,
              hasError: durationError,
              onTap: onTapDuration,
            ),
          ),
          for (final f in columns) ...[
            const SizedBox(width: _gap),
            Expanded(
              child: SetNumberField(
                controller: row.controllers[f.id]!,
                semanticLabel: Strings.intervalField(number, cardio.name(f)),
                decimal: !CardioLog.isWholeNumber(f),
                hasError: valueErrors.containsKey(f.id),
                onChanged: (_) => onChanged(),
              ),
            ),
          ],
          IconSquareButton(
            icon: AppIcons.close,
            iconSize: 16,
            color: t.muted,
            semanticLabel: Strings.removeInterval(number),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
