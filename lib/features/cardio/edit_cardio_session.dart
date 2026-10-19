import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_scaffold.dart';
import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/cardio.dart';
import '../../domain/models/models.dart';
import '../../shared/cardio_text.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/date_time_chips.dart';

/// Edit session for a cardio entry (CARDIO-8; not wireframed, built as
/// wireframe 25): the activity, the date and time chips, a Duration field
/// and one field per cardio field (visible ones, and hidden ones that hold
/// a value), Save changes and Delete session. Nothing is written until
/// Save; leaving with changes asks first (HIST-5).
class EditCardioSessionForm extends ConsumerStatefulWidget {
  const EditCardioSessionForm({super.key, required this.entry});

  final EntryDetail entry;

  @override
  ConsumerState<EditCardioSessionForm> createState() =>
      _EditCardioSessionFormState();
}

class _EditCardioSessionFormState extends ConsumerState<EditCardioSessionForm> {
  late ZonedInstant _at = widget.entry.entry.performedAt;
  late final String _initialDuration = CardioDuration.format(
    widget.entry.entry.durationSeconds ?? 0,
  );
  late final _duration = TextEditingController(text: _initialDuration);

  /// The fields shown, in order, with their opening text.
  late final List<({CardioField field, String initial})> _fields;
  final _controllers = <String, TextEditingController>{};
  String? _durationError;
  final _fieldErrors = <String, String>{};
  bool _busy = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final cardio = ref.read(cardioTextProvider);
    final values = widget.entry.cardioValues;
    _fields = [
      for (final f in widget.entry.cardioFields)
        if (!f.hidden || values[f.id] != null)
          (
            field: f,
            initial: values[f.id] == null
                ? ''
                : cardio.number(f, values[f.id]!),
          ),
    ];
    for (final f in _fields) {
      _controllers[f.field.id] = TextEditingController(text: f.initial);
    }
  }

  @override
  void dispose() {
    _duration.dispose();
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _dirty =>
      !_done &&
      (_at != widget.entry.entry.performedAt ||
          _duration.text.trim() != _initialDuration ||
          _fields.any(
            (f) => _controllers[f.field.id]!.text.trim() != f.initial.trim(),
          ));

  Future<void> _pickDate() async {
    final at = await pickEntryDate(context, ref, _at);
    if (at != null && mounted) setState(() => _at = at);
  }

  Future<void> _pickTime() async {
    final at = await pickEntryTime(context, ref, _at);
    if (at != null && mounted) setState(() => _at = at);
  }

  Future<void> _save() async {
    final result = CardioSessionEdit.validate(
      durationText: _duration.text,
      fields: [
        for (final f in _fields)
          (
            field: f.field,
            text: _controllers[f.field.id]!.text,
            initialText: f.initial,
            stored: widget.entry.cardioValues[f.field.id],
          ),
      ],
      distanceUnit: ref.read(currentSettingsProvider).distanceUnit,
    );
    final data = result.data;
    if (data == null) {
      setState(() {
        _durationError = switch (result.durationError) {
          null => null,
          final e => Strings.numberError(e),
        };
        _fieldErrors
          ..clear()
          ..addAll({
            for (final e in result.fieldErrors.entries)
              e.key: Strings.numberError(e.value),
          });
      });
      showAppSnack(context, Strings.fixSetErrors);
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
    final discard = await showConfirmDialog(
      context: context,
      title: Strings.discardChangesTitle,
      message: Strings.discardChangesBody,
      cancelLabel: Strings.keepEditing,
      confirmLabel: Strings.discard,
      confirmKind: AppButtonKind.dangerConfirm,
    );
    if (!discard || !mounted) return;
    setState(() => _done = true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final dates = ref.watch(dateFormatterProvider);
    final cardio = ref.watch(cardioTextProvider);
    final dateText = dates.shortDate(_at.localDate);
    final timeText = dates.time(
      _at,
      force24h: MediaQuery.alwaysUse24HourFormatOf(context),
    );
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
            AppButton.primary(
              label: Strings.saveChanges,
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
            const SizedBox(height: 18),
            AppTextField(
              label: Strings.fieldDuration,
              controller: _duration,
              hint: Strings.durationTypeHint,
              error: _durationError,
              keyboardType: TextInputType.datetime,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9:]')),
              ],
              onChanged: (_) => setState(() => _durationError = null),
            ),
            for (final f in _fields) ...[
              const SizedBox(height: AppSpace.lg),
              AppTextField(
                label: cardio.label(f.field),
                controller: _controllers[f.field.id]!,
                error: _fieldErrors[f.field.id],
                keyboardType: TextInputType.numberWithOptions(
                  decimal: !(f.field.preset?.isWholeNumber ?? false),
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(
                      (f.field.preset?.isWholeNumber ?? false)
                          ? '[0-9]'
                          : '[0-9.,]',
                    ),
                  ),
                ],
                onChanged: (_) =>
                    setState(() => _fieldErrors.remove(f.field.id)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
