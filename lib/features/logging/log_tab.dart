import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/log_rules.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/dashed_border.dart';
import '../../shared/widgets/date_time_chips.dart';
import '../../shared/widgets/number_entry_dialog.dart';
import '../../shared/widgets/set_row.dart';
import '../../shared/widgets/stepper_card.dart';
import 'log_providers.dart';
import 'rest_timer_bar.dart';
import 'rest_timer_controller.dart';

/// The Log tab (wireframes 7 and 18, PRODUCT_SPEC LOG-1..10).
///
/// Every Add set is written to the exercise's draft straight away (LOG-9);
/// leaving the screen never discards anything (LOG-7).
class LogTab extends ConsumerStatefulWidget {
  const LogTab({super.key, required this.exercise});

  final Exercise exercise;

  @override
  ConsumerState<LogTab> createState() => _LogTabState();
}

class _LogTabState extends ConsumerState<LogTab> {
  StepperValues? _values;

  /// Date/time for a draft that doesn't exist yet (LOG-1 default: now).
  late ZonedInstant _pendingAt = ZonedInstant.fromDateTime(
    ref.read(clockProvider).now(),
  );
  final _notes = TextEditingController();
  bool _notesLoaded = false;
  Timer? _notesDebounce;

  String get _exerciseId => widget.exercise.id;

  @override
  void initState() {
    super.initState();
    unawaited(_loadInitialValues());
  }

  @override
  void dispose() {
    _flushNotes();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadInitialValues() async {
    final entries = ref.read(entryRepositoryProvider);
    final draft = await entries.draftFor(_exerciseId);
    final last = draft == null
        ? await entries.lastFinishedSet(_exerciseId)
        : null;
    if (!mounted) return;
    setState(() {
      _values = LogRules.initialValues(
        draftLastSet: draft?.sets.lastOrNull?.data,
        lastFinishedSet: last,
      );
    });
  }

  ZonedInstant _now() =>
      ZonedInstant.fromDateTime(ref.read(clockProvider).now());

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ---- date and time (LOG-1, TIME-4, TIME-5) ----

  Future<void> _setPerformedAt(EntryDetail? draft, ZonedInstant at) async {
    if (draft == null) {
      setState(() => _pendingAt = at);
    } else {
      await ref
          .read(entryRepositoryProvider)
          .setDraftPerformedAt(draft.entry.id, at);
    }
  }

  Future<void> _pickDate(EntryDetail? draft, ZonedInstant current) async {
    final now = _now();
    final today = now.localDate.toDateTime();
    final w = current.wallClock;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(w.year, w.month, w.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (picked == null || !mounted) return;
    final rules = ref.read(timeZoneRulesProvider);
    final date = LocalDate.fromDateTime(picked);
    final wanted = rules.fromWallClock(
      DateTime(date.year, date.month, date.day, w.hour, w.minute),
    );
    if (LogRules.isFuture(wanted, now)) _snack(Strings.noFutureTimes);
    await _setPerformedAt(draft, LogRules.withDate(current, date, rules, now));
  }

  Future<void> _pickTime(EntryDetail? draft, ZonedInstant current) async {
    final w = current.wallClock;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: w.hour, minute: w.minute),
    );
    if (picked == null || !mounted) return;
    final now = _now();
    final rules = ref.read(timeZoneRulesProvider);
    final d = current.localDate;
    final wanted = rules.fromWallClock(
      DateTime(d.year, d.month, d.day, picked.hour, picked.minute),
    );
    if (LogRules.isFuture(wanted, now)) _snack(Strings.noFutureTimes);
    await _setPerformedAt(
      draft,
      LogRules.withTime(current, picked.hour, picked.minute, rules, now),
    );
  }

  // ---- steppers (LOG-2) ----

  /// Applies [change] to the *current* values, so several taps within one
  /// frame all count.
  void _update(StepperValues Function(StepperValues v) change) =>
      setState(() => _values = change(_values!));

  Future<void> _typeReps(StepperValues v) async {
    final value = await showNumberEntryDialog(
      context: context,
      title: Strings.fieldReps,
      initialText: '${v.reps}',
      decimal: false,
    );
    if (value != null && mounted) {
      _update((v) => (reps: value.toInt(), weightKg: v.weightKg));
    }
  }

  Future<void> _typeWeight(StepperValues v) async {
    final unit = ref.read(currentSettingsProvider).weightUnit;
    final numbers = ref.read(numberFormatterProvider);
    final value = await showNumberEntryDialog(
      context: context,
      title: Strings.fieldWeight(unit),
      initialText: numbers.weight(v.weightKg, unit),
      decimal: true,
    );
    if (value != null && mounted) {
      _update(
        (v) => (
          reps: v.reps,
          weightKg: LogRules.typedWeightKg(value.toDouble(), unit),
        ),
      );
    }
  }

  // ---- Add set (LOG-4) and notes (DRAFT-2) ----

  Future<void> _addSet(EntryDetail? draft) async {
    // Read the current values, not a build-time copy (fast taps).
    final set = LogRules.setToAdd(_values!, widget.exercise.type);
    if (set == null) {
      _snack(Strings.needOneRep);
      return;
    }
    _notesDebounce?.cancel();
    await ref
        .read(entryRepositoryProvider)
        .addDraftSet(
          exerciseId: _exerciseId,
          set: set,
          performedAt: draft?.entry.performedAt ?? _pendingAt,
          notes: _notes.text,
        );
    ref.read(restTimerProvider.notifier).restart();
  }

  void _onNotesChanged(EntryDetail? draft) {
    if (draft == null) return; // saved with the first set
    _notesDebounce?.cancel();
    _notesDebounce = Timer(
      const Duration(milliseconds: 400),
      () => ref
          .read(entryRepositoryProvider)
          .setDraftNotes(draft.entry.id, _notes.text),
    );
  }

  void _flushNotes() {
    final pending = _notesDebounce;
    if (pending == null || !pending.isActive) return;
    pending.cancel();
    final draft = ref.read(draftProvider(_exerciseId)).value;
    if (draft != null) {
      unawaited(
        ref
            .read(entryRepositoryProvider)
            .setDraftNotes(draft.entry.id, _notes.text),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final draftValue = ref.watch(draftProvider(_exerciseId));
    final values = _values;
    if (!draftValue.hasValue || values == null) return const SizedBox.shrink();
    final draft = draftValue.value;
    if (!_notesLoaded) {
      _notes.text = draft?.entry.notes ?? '';
      _notesLoaded = true;
    }

    final t = context.tokens;
    final text = context.text;
    final unit = ref.watch(currentSettingsProvider.select((s) => s.weightUnit));
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final at = draft?.entry.performedAt ?? _pendingAt;
    final force24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final dateText = dates.shortDate(at.localDate);
    final timeText = dates.time(at, force24h: force24h);
    final sets = draft?.sets ?? const <WorkoutSet>[];
    final hasWeight = widget.exercise.type.hasWeight;

    final reps = StepperCard(
      label: Strings.fieldReps,
      value: '${values.reps}',
      dimmed: values.reps == 0,
      decreaseLabel: Strings.decreaseReps,
      increaseLabel: Strings.increaseReps,
      valueSemanticLabel: Strings.typeValue(
        '${Strings.fieldReps} ${values.reps}',
      ),
      onDecrease: () => _update(
        (v) => (reps: LogRules.stepReps(v.reps, -1), weightKg: v.weightKg),
      ),
      onIncrease: () => _update(
        (v) => (reps: LogRules.stepReps(v.reps, 1), weightKg: v.weightKg),
      ),
      onTapValue: () => _typeReps(values),
    );
    final weightText = numbers.weight(values.weightKg, unit);
    final weight = StepperCard(
      label: Strings.fieldWeight(unit),
      value: weightText,
      dimmed: values.weightKg == 0 && values.reps == 0,
      decreaseLabel: Strings.decreaseWeight,
      increaseLabel: Strings.increaseWeight,
      valueSemanticLabel: Strings.typeValue(
        '${Strings.fieldWeight(unit)} $weightText',
      ),
      onDecrease: () => _update(
        (v) => (
          reps: v.reps,
          weightKg: LogRules.stepWeightKg(v.weightKg, -1, unit),
        ),
      ),
      onIncrease: () => _update(
        (v) => (
          reps: v.reps,
          weightKg: LogRules.stepWeightKg(v.weightKg, 1, unit),
        ),
      ),
      onTapValue: () => _typeWeight(values),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        14,
        AppSpace.screen,
        AppSpace.xxl,
      ),
      children: [
        DateTimeChips(
          date: dateText,
          time: timeText,
          dateSemanticLabel: Strings.dateChip(dateText),
          timeSemanticLabel: Strings.timeChip(timeText),
          onPickDate: () => _pickDate(draft, at),
          onPickTime: () => _pickTime(draft, at),
        ),
        const SizedBox(height: AppSpace.md),
        if (hasWeight)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: reps),
                const SizedBox(width: AppSpace.md),
                Expanded(child: weight),
              ],
            ),
          )
        else
          reps,
        const SizedBox(height: AppSpace.md),
        AppButton.primary(
          label: Strings.addSet,
          expand: true,
          onPressed: () => _addSet(draft),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  Strings.thisSession.toUpperCase(),
                  style: text.sectionLabel,
                ),
              ),
            ),
            if (sets.isNotEmpty)
              Text(Strings.setCount(sets.length), style: text.hint),
          ],
        ),
        const SizedBox(height: 6),
        if (sets.isEmpty)
          DashedBorder(
            radius: AppRadius.card,
            color: t.lineStrong,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              child: Column(
                children: [
                  Text(
                    Strings.noSetsTitle,
                    textAlign: TextAlign.center,
                    style: text.bodyStrong,
                  ),
                  const SizedBox(height: AppSpace.xxs),
                  Text(
                    Strings.noSetsBody,
                    textAlign: TextAlign.center,
                    style: text.smallNote,
                  ),
                ],
              ),
            ),
          )
        else ...[
          for (final s in sets)
            SetRow(
              number: s.position,
              text: numbers.set(s.reps, s.weightKg, unit),
              removeLabel: Strings.deleteSet(s.position),
              onRemove: () =>
                  ref.read(entryRepositoryProvider).removeDraftSet(s.id),
            ),
          const SizedBox(height: AppSpace.md),
          _NotesField(
            controller: _notes,
            onChanged: (_) => _onNotesChanged(draft),
          ),
        ],
      ],
    );
  }
}

class _NotesField extends StatelessWidget {
  const _NotesField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: t.line),
    );
    return Semantics(
      label: Strings.notes,
      textField: true,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        maxLines: null,
        textCapitalization: TextCapitalization.sentences,
        style: context.text.body,
        decoration: InputDecoration(
          hintText: Strings.notesPlaceholder,
          hintStyle: context.text.body.copyWith(color: t.muted),
          fillColor: t.surface,
          isDense: true,
          constraints: const BoxConstraints(minHeight: 48),
          // 13 + one 15 px line + 13 = the drawn 48 dp.
          // 15 dp text inset minus the 4 dp Material adds (see app_theme).
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 13,
          ),
          border: border,
          enabledBorder: border,
        ),
      ),
    );
  }
}

/// The Log screen's bottom bar: rest timer and Finish exercise (LOG-6).
class LogBottomBar extends ConsumerWidget {
  const LogBottomBar({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(draftProvider(exerciseId)).value;
    final canFinish = draft != null && draft.sets.isNotEmpty;
    return BottomActionBar(
      top: 12,
      bottom: 20,
      children: [
        const RestTimerBar(),
        const SizedBox(height: AppSpace.sm),
        AppButton(
          kind: AppButtonKind.accentOutline,
          label: Strings.finishExercise,
          onPressed: canFinish
              ? () async {
                  await ref
                      .read(entryRepositoryProvider)
                      .finishDraft(draft.entry.id);
                  if (context.mounted) context.go(Routes.home);
                }
              : null,
        ),
      ],
    );
  }
}
