import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/services/finish_entry.dart';
import '../../app/services/timer_alerts_watcher.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/hints.dart';
import '../../domain/hold.dart';
import '../../domain/log_rules.dart';
import '../../domain/models/models.dart';
import '../../domain/supersets.dart';
import '../../domain/timer_alerts.dart';
import '../../domain/typed_time.dart';
import '../../domain/unusual_values.dart';
import '../../shared/date_time_modal.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/animated_rows.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/dashed_border.dart';
import '../../shared/widgets/date_time_button.dart';
import '../../shared/widgets/number_entry_dialog.dart';
import '../../shared/widgets/set_row.dart';
import '../../shared/widgets/stepper_card.dart';
import '../../shared/widgets/typed_time_dialog.dart';
import '../../shared/widgets/unit_switch.dart';
import '../../shared/widgets/warning_line.dart';
import '../hints/hint_visit.dart';
import '../hold/hold_card_button.dart';
import '../hold/hold_clock.dart';
import '../hold/hold_controller.dart';
import '../routines/run_flow.dart';
import '../warnings/unusual_warnings.dart';
import 'exercise_rest_time.dart';
import 'log_hints.dart';
import 'log_providers.dart';
import 'note_button.dart';
import 'note_sheet.dart';
import 'rest_timer_bar.dart';
import 'rest_timer_controller.dart';
import 'superset_member.dart';

/// The Log tab (wireframes 7, 18 and 42, PRODUCT_SPEC LOG-1..12).
///
/// Every Add set is written to the exercise's draft straight away (LOG-9);
/// leaving the screen never discards anything (LOG-7), except a set edit
/// not yet saved (FIX-33e).
class LogTab extends ConsumerStatefulWidget {
  const LogTab({super.key, required this.exercise, this.superset});

  final Exercise exercise;

  /// Set when this tab is one member of a superset's combined Log
  /// (SSET-4): "Round N" above the cards, THIS SESSION by round with
  /// every member's sets, and Add set moves on to the next member.
  final SupersetMember? superset;

  @override
  ConsumerState<LogTab> createState() => _LogTabState();
}

class _LogTabState extends ConsumerState<LogTab>
    with HintVisitState<LogTab, Hint> {
  StepperValues? _values;

  /// The Time card's value in seconds, a timed exercise only (TIME-4
  /// (sprint 8)): the goal, 0 = no target; a set's time while it is
  /// edited.
  late int _hold = LogRules.holdGoal(widget.exercise);

  /// The sets of the most recent finished session, for the set-by-set
  /// pre-fill (LOG-3'). Loaded once when the tab opens.
  List<SetData> _lastSession = const [];

  /// The time picked for a session that has no draft yet; `null` while
  /// unchanged, and the first Add set then stamps the draft with "now", so
  /// its time equals its `createdAt` and it doesn't read as changed (A58).
  ZonedInstant? _pickedAt;

  /// The draft set loaded into the steppers to be edited (FIX-33), or
  /// `null` while adding. It lives only in this state, so leaving the
  /// screen drops the edit without asking (FIX-33e).
  String? _editingSetId;

  /// Whether this visit has shown the tab with no sets, so the first set
  /// added slides in too (ANIM-6); sets already there when it opens don't.
  var _sawNoSets = false;

  /// This exercise's hold just ended: the next set the draft gains (Add on
  /// the stopwatch, TIME-10) pre-fills the steppers again (LOG-3a).
  var _holdEnded = false;

  String get _exerciseId => widget.exercise.id;

  @override
  void initState() {
    super.initState();
    unawaited(_loadInitialValues());
    widget.superset?.editRequest.addListener(_takeEditRequest);
  }

  @override
  void dispose() {
    widget.superset?.editRequest.removeListener(_takeEditRequest);
    super.dispose();
  }

  /// The combined Log asks this member to edit one of its sets.
  void _takeEditRequest() {
    final request = widget.superset?.editRequest;
    final set = request?.value;
    if (set == null || !mounted || _values == null) return;
    request!.value = null;
    _startEdit(set);
  }

  /// Pre-fills the steppers for the next set (LOG-3', LOG-3b: also when
  /// resuming a draft, from its set count).
  Future<void> _loadInitialValues() async {
    final entries = ref.read(entryRepositoryProvider);
    final draft = await entries.draftFor(_exerciseId);
    final last = await entries.lastFinishedSets(_exerciseId);
    if (!mounted) return;
    setState(() {
      _lastSession = last;
      _values = LogRules.prefill(
        lastSession: last,
        current: draft?.setData ?? const [],
      );
    });
  }

  void _snack(String message) => showAppSnack(context, message);

  // ---- date and time (LOG-11, LOG-12, TIME-4, TIME-5) ----

  /// Opens the Date and time modal. Without a draft the choice is kept for
  /// the first Add set; with one it is saved to the draft at once, so it
  /// survives leaving and resuming (DRAFT-2). Reset goes back to now, or
  /// ("Reset to start", DT-2) to the draft's `createdAt`, the time an
  /// unchanged draft has.
  Future<void> _openDateTime(EntryDetail? draft) async {
    final now = zonedNow(ref);
    if (draft == null) {
      final picked = await showDateTimeModal(
        context,
        initial: _pickedAt ?? now,
        resetTo: now,
        referenceMillis: now.utcMillis,
      );
      if (picked == null || !mounted) return;
      setState(
        () => _pickedAt = LogRules.isTimeChanged(picked, now.utcMillis)
            ? picked
            : null,
      );
      return;
    }
    final created = draft.entry.createdAtMillis;
    final picked = await showDateTimeModal(
      context,
      initial: draft.entry.performedAt,
      resetTo: ZonedInstant.fromDateTime(
        DateTime.fromMillisecondsSinceEpoch(created),
      ),
      referenceMillis: created,
      hasStart: true,
    );
    if (picked == null || !mounted) return;
    if (picked != draft.entry.performedAt) {
      await ref
          .read(entryRepositoryProvider)
          .setDraftPerformedAt(draft.entry.id, picked);
    }
  }

  // ---- kg | lb switch (UNIT-13) ----

  /// Sets the exercise's own unit, as Edit exercise would. The steppers
  /// hold kg, so the number shown converts and the weight stays the same.
  /// Tapping the unit already in use changes nothing.
  Future<void> _switchUnit(WeightUnit current, WeightUnit chosen) async {
    if (chosen == current) return;
    await ref
        .read(exerciseRepositoryProvider)
        .setWeightUnit(_exerciseId, chosen);
  }

  // ---- steppers (LOG-2) ----

  /// Applies [change] to the *current* values, so several taps within one
  /// frame all count.
  void _update(StepperValues Function(StepperValues v) change) {
    setState(() => _values = change(_values!));
    // TIME-10: Add on the stopwatch saves the Weight card's value, but not
    // the one of an earlier set that is being edited (FIX-33).
    if (_editingSetId != null) return;
    ref.read(holdProvider.notifier).setWeight(_exerciseId, _values!.weightKg);
  }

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
    final unit = widget.exercise.effectiveWeightUnit(
      ref.read(currentSettingsProvider),
    );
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
          weightKg: LogRules.typedWeightKg(
            value.toDouble(),
            unit,
            currentKg: v.weightKg,
          ),
        ),
      );
    }
  }

  /// This visit's hint (H1, then H2 on a later visit), once a set exists.
  Hint? _hint(int setCount) {
    // No hints on a superset's combined Log (not wireframed).
    if (widget.superset != null) return null;
    final seen = ref.watch(tutorialStateProvider).value?.seen;
    return visitHint(
      seen == null
          ? const []
          : HintRules.logDue(seen: seen, setCount: setCount),
      onShown: ref.read(installStateRepositoryProvider).markHintSeen,
    );
  }

  // ---- Add set (LOG-4) ----

  Future<void> _addSet(EntryDetail? draft) async {
    // Read the current values, not a build-time copy (fast taps).
    final set = LogRules.setToAdd(_values!, widget.exercise, seconds: _hold);
    if (set == null) {
      _snack(_needMore);
      return;
    }
    // TIME-4 (sprint 8): the Time card's value is the goal the next visit
    // starts from.
    if (widget.exercise.isTimed && _hold != widget.exercise.timeGoalSeconds) {
      await ref
          .read(exerciseRepositoryProvider)
          .setTimeGoal(_exerciseId, _hold);
    }
    await ref
        .read(entryRepositoryProvider)
        .addDraftSet(
          exerciseId: _exerciseId,
          set: set,
          performedAt: draft?.entry.performedAt ?? _pickedAt ?? zonedNow(ref),
        );
    // The next set starts from the last session's set k+1, not from what
    // was just typed (LOG-3a). Read the draft fresh: a build-time copy can
    // be stale after fast taps.
    final fresh = await ref.read(entryRepositoryProvider).draftFor(_exerciseId);
    if (mounted) {
      setState(() {
        _values = LogRules.prefill(
          lastSession: _lastSession,
          current: fresh?.setData ?? const [],
        );
      });
    }
    // SSET-5, SSET-6: in a superset the combined Log moves on and starts
    // the rest after the round's last member only.
    if (widget.superset case final superset?) {
      superset.onAdded(restHandled: false);
      return;
    }
    // TIMER-1': only when "Start timer after each set" is on (SET-9), and
    // never over a running or paused timer (TIMER-1 (sprint 7)) or beside
    // another exercise's hold (TIME-11).
    if (ref.read(currentSettingsProvider).autoStartRestTimer &&
        !(ref.read(holdProvider)?.isRunning ?? false)) {
      ref
          .read(restTimerProvider.notifier)
          .afterSet(
            restSeconds: ref.read(exerciseRestSecondsProvider(_exerciseId)),
            exerciseId: _exerciseId,
          );
    }
  }

  // ---- editing a draft set (FIX-33) ----

  /// Loads [set] into the steppers and highlights its row (FIX-33b); a
  /// time set's hold goes into the Time card.
  void _startEdit(WorkoutSet set) => setState(() {
    _editingSetId = set.id;
    _values = LogRules.valuesOf(set.data);
    _hold = set.durationSeconds ?? _hold;
  });

  /// Back to adding: the steppers show the next set again (LOG-3'), and
  /// the Time card its goal.
  void _endEdit(List<SetData> current) => setState(() {
    _editingSetId = null;
    final next = LogRules.prefill(lastSession: _lastSession, current: current);
    // While its hold is on, the card shows the weight Add will save.
    final hold = ref.read(holdProvider);
    final held = hold?.exerciseId == _exerciseId ? hold?.weightKg : null;
    _values = (reps: next.reps, weightKg: held ?? next.weightKg);
    _hold = LogRules.holdGoal(widget.exercise);
  });

  // ---- the stopwatch (TIME-5 to TIME-11 (sprint 8)) ----

  /// The play button: starts a hold on the Time card's value (the goal)
  /// and opens the stopwatch on its lead-in (TIME-15). "Last set" is the session's last set, else
  /// the last finished session's (A120).
  Future<void> _startHold(EntryDetail? draft) async {
    final sets = draft?.setData ?? const <SetData>[];
    final last = sets.isNotEmpty ? sets.last : _lastSession.lastOrNull;
    await ref
        .read(holdProvider.notifier)
        .start(
          exerciseId: _exerciseId,
          goalSeconds: _hold,
          setNumber: sets.length + 1,
          weightKg: widget.exercise.useWeight ? _values!.weightKg : null,
          lastSetSeconds: last?.durationSeconds,
          performedAt: draft == null ? _pickedAt : null,
          restSeconds: widget.superset?.holdRest,
        );
    if (mounted && ref.read(holdProvider)?.exerciseId == _exerciseId) {
      _openStopwatch();
    }
  }

  /// The filled button on the card: stops the hold and shows the result,
  /// or cancels it before its start (TIME-18, TIME-19).
  void _stopHold() {
    ref.read(holdProvider.notifier).stop();
    if (ref.read(holdProvider) != null) _openStopwatch();
  }

  void _openStopwatch() => unawaited(context.push<void>(Routes.stopwatch));

  /// The Time card while this exercise's hold is on (board 135): the time
  /// held in the mark colour, "of 1:00", −/+ faded, the stop button. In
  /// the lead-in 3, 2, 1 and "Starting in 3… · of 1:00" (board 183).
  Widget _runningTime(Hold hold) => HoldClock(
    hold: hold,
    builder: (context, time) {
      final leadIn = time.leadIn > 0;
      final shown = leadIn ? '${time.leadIn}' : formatHold(time.elapsed);
      final target = hold.hasGoal
          ? Strings.holdOf(formatHold(hold.goalSeconds))
          : Strings.noTarget;
      return StepperCard(
        label: Strings.fieldTime,
        value: shown,
        valueColor: leadIn ? null : context.tokens.mark,
        subline: leadIn ? Strings.startingInOf(time.leadIn, target) : target,
        stepsFaded: true,
        headerTrailing: HoldCardButton(
          running: true,
          leadIn: leadIn,
          onPressed: _stopHold,
        ),
        decreaseLabel: Strings.decreaseTime,
        increaseLabel: Strings.increaseTime,
        valueSemanticLabel: leadIn
            ? Strings.startingIn(time.leadIn)
            : Strings.holdElapsed(shown),
        onDecrease: null,
        onIncrease: null,
        onTapValue: _openStopwatch,
      );
    },
  );

  /// What Add set says when there is nothing to save (LOG-4).
  String get _needMore =>
      widget.exercise.isTimed ? Strings.needOneSecond : Strings.needOneRep;

  /// The Time card's value, typed in the shared pop-up (POP-3).
  Future<void> _typeHold() async {
    final seconds = await showTypedTimeDialog(
      context: context,
      title: Strings.fieldTime,
      note: Strings.timeGoalNote,
      initialSeconds: _hold,
      kind: TypedTimeKind.goal,
    );
    if (seconds != null && mounted) setState(() => _hold = seconds);
  }

  void _cancelEdit() =>
      _endEdit(ref.read(draftProvider(_exerciseId)).value?.setData ?? const []);

  /// "Save set N": replaces the set's reps and weight. The draft's date and
  /// time stay as they are (FIX-33d), and the rest timer doesn't start: no
  /// set was added.
  Future<void> _saveEdit(String setId) async {
    final set = LogRules.setToAdd(_values!, widget.exercise, seconds: _hold);
    if (set == null) {
      _snack(_needMore);
      return;
    }
    final entries = ref.read(entryRepositoryProvider);
    await entries.updateDraftSet(setId, set);
    final fresh = await entries.draftFor(_exerciseId);
    if (mounted && _editingSetId == setId) _endEdit(fresh?.setData ?? const []);
  }

  /// The X on a set; removing the set being edited ends the edit.
  Future<void> _removeSet(String setId) async {
    final entries = ref.read(entryRepositoryProvider);
    await entries.removeDraftSet(setId);
    if (!mounted || _editingSetId != setId) return;
    final fresh = await entries.draftFor(_exerciseId);
    if (mounted) _endEdit(fresh?.setData ?? const []);
  }

  // ---- the session's note (LOG-1 (sprint 5), DRAFT-2) ----

  /// The note sheet; Save writes the note to the draft once (empty text
  /// clears it), Cancel leaves it as it was.
  Future<void> _editNote() async {
    // The button shows only while the draft has a set (Q52).
    final draft = ref.read(draftProvider(_exerciseId)).value;
    if (draft == null) return;
    // Read the repository before the await: the tab may be gone after.
    final entries = ref.read(entryRepositoryProvider);
    final note = await showNoteSheet(context, note: draft.entry.notes);
    if (note == null) return;
    await entries.setDraftNotes(draft.entry.id, note);
  }

  /// THIS SESSION on a superset's combined Log (SSET-4, boards 166,
  /// 167): the label and this member's note button, then the sets of
  /// every member by round ("ROUND 1" and a rule), each row with the
  /// member's name over the set, and "Up next" for this member's next set.
  /// The pencil on another member's set switches to it.
  List<Widget> _supersetSession(
    SupersetMember superset,
    List<WorkoutSet> own,
    WorkoutSet? editing,
    String? changedText,
  ) {
    final t = context.tokens;
    final text = context.text;
    final settings = ref.watch(currentSettingsProvider);
    final numbers = ref.watch(numberFormatterProvider);
    final members = superset.members;
    final setsByMember = [
      for (var m = 0; m < members.length; m++)
        m == superset.index
            ? own
            : ref.watch(draftProvider(members[m].id)).value?.sets ??
                  const <WorkoutSet>[],
    ];
    final rounds = SupersetRounds.rows(setsByMember, selected: superset.index);
    final entries = ref.read(entryRepositoryProvider);
    return [
      const SizedBox(height: AppSpace.xxs),
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.minTouch),
        child: Row(
          children: [
            Expanded(child: _SessionLabel(changedText: changedText)),
            if (own.isNotEmpty)
              Transform.translate(
                offset: const Offset(AppSpace.xs, 0),
                child: NoteButton(
                  hasNote:
                      ref
                          .watch(draftProvider(_exerciseId))
                          .value
                          ?.entry
                          .notes !=
                      null,
                  onPressed: _editNote,
                ),
              ),
          ],
        ),
      ),
      for (final round in rounds) ...[
        const SizedBox(height: AppSpace.xs),
        Semantics(
          header: true,
          child: Row(
            children: [
              Text(
                Strings.roundHeader(round.number).toUpperCase(),
                style: text.drawerSection,
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Container(height: AppSize.border, color: t.divider),
              ),
            ],
          ),
        ),
        for (final slot in round.slots)
          if (slot.set case final s?)
            SetRow(
              key: ValueKey(s.id),
              number: s.position,
              label: members[slot.member].name,
              text: numbers.set(
                s.data,
                members[slot.member].effectiveWeightUnit(settings),
                useWeight: members[slot.member].useWeight,
              ),
              editing: slot.member == superset.index && s.id == editing?.id,
              editLabel: Strings.editSetOf(
                members[slot.member].name,
                s.position,
              ),
              onEdit: slot.member == superset.index
                  ? () => _startEdit(s)
                  : () => superset.onEditOther(slot.member, s),
              removeLabel: Strings.deleteSetOf(
                members[slot.member].name,
                s.position,
              ),
              onRemove: slot.member == superset.index
                  ? () => _removeSet(s.id)
                  : () => unawaited(entries.removeDraftSet(s.id)),
            )
          else
            _UpNextRow(number: round.number, name: members[slot.member].name),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final draftValue = ref.watch(draftProvider(_exerciseId));
    final values = _values;
    if (!draftValue.hasValue || values == null) return const SizedBox.shrink();
    final draft = draftValue.value;

    final t = context.tokens;
    final text = context.text;
    // UNIT-11: steppers, typed input and set rows in the exercise's unit.
    final unit = widget.exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    // LOG-12: the marker and the header time when the time was changed.
    final changedAt = LogRules.changedAt(
      draftPerformedAt: draft?.entry.performedAt,
      draftCreatedAtMillis: draft?.entry.createdAtMillis,
      pickedAt: _pickedAt,
    );
    final changedText = changedAt == null
        ? null
        : dates.dayMonthTime(
            changedAt,
            force24h: MediaQuery.alwaysUse24HourFormatOf(context),
          );
    final sets = draft?.sets ?? const <WorkoutSet>[];
    if (draftValue.hasValue && sets.isEmpty) _sawNoSets = true;
    final editing = sets.where((s) => s.id == _editingSetId).firstOrNull;
    final hasWeight = widget.exercise.useWeight;
    final timed = widget.exercise.isTimed;
    final hint = _hint(sets.length);
    final anyHold = ref.watch(holdProvider);
    final hold = anyHold?.exerciseId == _exerciseId ? anyHold : null;
    ref
      ..listen(holdProvider, (before, after) {
        if (before?.exerciseId == _exerciseId && after == null) {
          _holdEnded = true;
        }
      })
      ..listen(draftProvider(_exerciseId), (before, after) {
        final grew =
            (after.value?.sets.length ?? 0) > (before?.value?.sets.length ?? 0);
        if (_holdEnded && grew && after.value != null) {
          _holdEnded = false;
          // A set being edited keeps its values in the cards (FIX-33).
          if (_editingSetId == null) {
            setState(
              () => _values = LogRules.prefill(
                lastSession: _lastSession,
                current: after.value!.setData,
              ),
            );
          }
          // SSET-7: a finished hold counts as the member's set.
          widget.superset?.onAdded(restHandled: true);
        }
      });

    // WARN-1, WARN-5: the weight of a weighted exercise, the reps of a Reps
    // only one, the time (then the weight) of a timed one, against the last
    // finished sessions (live; never blocking, WARN-2). A 0:00 goal is no
    // target, not a time to check.
    final references =
        ref
            .watch(
              unusualReferenceProvider((
                exerciseId: _exerciseId,
                excludeEntryId: null,
              )),
            )
            .value ??
        const {};
    double valueOf(UnusualKind kind) => switch (kind) {
      UnusualKind.reps => values.reps.toDouble(),
      UnusualKind.duration => _hold.toDouble(),
      _ => values.weightKg,
    };
    final warnings = <(UnusualKind, UnusualWarning)>[
      if (hold == null)
        for (final kind in UnusualValues.kindsFor(widget.exercise))
          if (!(kind == UnusualKind.duration && _hold == 0))
            if (UnusualValues.check(valueOf(kind), references[kind], kind)
                case final w?)
              (kind, w),
    ];
    bool warned(UnusualKind kind) => warnings.any((w) => w.$1 == kind);
    final warning = warnings.firstOrNull;

    final reps = StepperCard(
      label: Strings.fieldReps,
      value: '${values.reps}',
      dimmed: values.reps == 0,
      warned: warned(UnusualKind.reps),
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
      label: Strings.fieldWeightPlain,
      headerTrailing: UnitSwitch(
        unit: unit,
        onChanged: (chosen) => _switchUnit(unit, chosen),
      ),
      value: weightText,
      dimmed: values.weightKg == 0 && (timed || values.reps == 0),
      warned: warned(UnusualKind.weight),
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
    // TIME-4 (sprint 8), boards 133, 134, 136: in the place of the Reps
    // card, with the same look; the value is the goal.
    final holdText = formatHold(_hold);
    final time = StepperCard(
      label: Strings.fieldTime,
      value: holdText,
      dimmed: _hold == 0,
      warned: warned(UnusualKind.duration),
      // An empty line keeps the card's height when there is a target.
      subline: _hold == 0 ? Strings.noTarget : ' ',
      decreaseLabel: Strings.decreaseTime,
      increaseLabel: Strings.increaseTime,
      valueSemanticLabel: Strings.typeValue('${Strings.fieldTime} $holdText'),
      onDecrease: _hold == 0
          ? null
          : () => setState(() => _hold = LogRules.stepHold(_hold, -1)),
      onIncrease: _hold >= LogRules.maxHoldSeconds
          ? null
          : () => setState(() => _hold = LogRules.stepHold(_hold, 1)),
      onTapValue: _typeHold,
      // TIME-5: the play button; off while a set is edited or another
      // exercise's hold is on (one hold at a time, A119).
      headerTrailing: HoldCardButton(
        running: false,
        onPressed: anyHold == null && editing == null
            ? () => _startHold(draft)
            : null,
      ),
    );
    final count = timed ? (hold == null ? time : _runningTime(hold)) : reps;

    final superset = widget.superset;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpace.screen,
        superset == null ? 14 : AppSpace.md,
        AppSpace.screen,
        AppSpace.xxl,
      ),
      children: [
        if (superset != null) _RoundHeader(superset: superset),
        if (hasWeight)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: count),
                const SizedBox(width: AppSpace.md),
                Expanded(child: weight),
              ],
            ),
          )
        else
          count,
        // WARN-2 (boards 114 to 116): the line 12 below the cards, the
        // button 12 below it, outlined in coral and relabelled; one line
        // per unusual value, the time first (WARN-5).
        for (final (kind, w) in warnings) ...[
          const SizedBox(height: AppSpace.md),
          WarningLine(
            unusualMessage(
              w,
              kind,
              numbers: numbers,
              unit: unit,
              timeSet: widget.exercise.isTimed,
            ),
          ),
        ],
        const SizedBox(height: AppSpace.md),
        Row(
          children: [
            Expanded(
              child: AppButton(
                kind: warning == null
                    ? AppButtonKind.primary
                    : AppButtonKind.warning,
                label: warning != null
                    ? (editing == null ? Strings.addAnyway : Strings.saveAnyway)
                    : editing == null
                    ? Strings.addSet
                    : Strings.saveSet(editing.position),
                expand: true,
                // Board 135: no Add set while the hold is on (TIME-5).
                onPressed: hold != null
                    ? null
                    : editing == null
                    ? () => _addSet(draft)
                    : () => _saveEdit(editing.id),
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            // FIX-33c: Cancel replaces the date button while editing.
            if (editing != null)
              SizedBox(
                width: AppSize.cancelEditWidth,
                child: Semantics(
                  label: Strings.cancelEditingSet,
                  excludeSemantics: true,
                  button: true,
                  onTap: _cancelEdit,
                  child: AppButton.secondary(
                    label: Strings.cancel,
                    expand: true,
                    onPressed: _cancelEdit,
                  ),
                ),
              )
            else
              DateTimeButton(
                changed: changedText != null,
                semanticLabel: Strings.changeDateTime,
                semanticValue: changedText == null
                    ? null
                    : Strings.sessionTimeChanged(changedText),
                onPressed: () => _openDateTime(draft),
              ),
          ],
        ),
        // H1 and H2 (wireframes 65, 68); hidden while a set is edited,
        // when the date button they explain gives way to Cancel.
        if (editing == null && hint == Hint.firstSet) ...[
          const SizedBox(height: 14),
          FirstSetHintCard(onDismiss: dismissHint),
        ],
        if (editing == null && hint == Hint.dateButton) ...[
          const SizedBox(height: AppSpace.md),
          DateHintCallout(onDismiss: dismissHint),
        ],
        if (superset != null)
          ..._supersetSession(superset, sets, editing, changedText)
        else if (sets.isEmpty) ...[
          // Wireframe 18 is unchanged: no note before the first set (Q52).
          const SizedBox(height: 18),
          _SessionLabel(changedText: changedText),
          const SizedBox(height: 6),
          DashedBorder(
            radius: AppRadius.card,
            color: t.border2,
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
          ),
        ] else ...[
          // LOG-1 (sprint 5): a 44 dp row, 4 dp below the buttons, with the
          // set count beside the label and the note button at its end.
          const SizedBox(height: AppSpace.xxs),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.minTouch),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(child: _SessionLabel(changedText: changedText)),
                      const SizedBox(width: AppSpace.sm),
                      Text(Strings.setCount(sets.length), style: text.hint),
                    ],
                  ),
                ),
                // Markup: margin-right -8, so the icon lines up with the
                // set rows' buttons.
                Transform.translate(
                  offset: const Offset(AppSpace.xs, 0),
                  child: NoteButton(
                    hasNote: draft?.entry.notes != null,
                    onPressed: _editNote,
                  ),
                ),
              ],
            ),
          ),
          // New sets slide in, removed ones collapse (ANIM-6, ANIM-9).
          AnimatedRows(
            items: sets,
            animateFirst: _sawNoSets,
            keyOf: (s) => s.id,
            builder: (context, s, arriving) => SetRow(
              number: s.position,
              text: numbers.set(
                s.data,
                unit,
                useWeight: widget.exercise.useWeight,
              ),
              editing: s.id == editing?.id,
              editLabel: Strings.editSet(s.position),
              onEdit: () => _startEdit(s),
              removeLabel: Strings.deleteSet(s.position),
              onRemove: () => _removeSet(s.id),
              arriving: arriving,
            ),
          ),
        ],
      ],
    );
  }
}

/// The selected member's next set in THIS SESSION (SSET-4): its number,
/// its name and "Up next" (mono 14, `primaryText`), 52 dp with
/// a hairline under it.
class _UpNextRow extends StatelessWidget {
  const _UpNextRow({required this.number, required this.name});

  final int number;
  final String name;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.supersetSetRow),
      foregroundDecoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.divider)),
      ),
      child: MergeSemantics(
        child: Row(
          children: [
            SetNumberBadge(number: number, size: 26),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name, style: text.hint),
                  Text(
                    Strings.upNext,
                    style: text.mono.copyWith(color: t.primaryText),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Round 2" and "Rest starts after Pull-Up" above the cards of a
/// superset's combined Log (SSET-4, boards 166, 167): 14/700 and 12 muted
/// on one baseline, 10 dp above the cards.
class _RoundHeader extends ConsumerWidget {
  const _RoundHeader({required this.superset});

  final SupersetMember superset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = [
      for (final m in superset.members)
        ref.watch(draftProvider(m.id)).value?.sets.length ?? 0,
    ];
    final text = context.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              Strings.supersetRound(
                SupersetRounds.round(counts, superset.index),
              ),
              style: text.roundTitle,
            ),
          ),
          Flexible(
            child: Text(
              Strings.restStartsAfter(superset.members.last.name),
              textAlign: TextAlign.right,
              style: text.hint,
            ),
          ),
        ],
      ),
    );
  }
}

/// "THIS SESSION", or "THIS SESSION · 10/10 09:00" when the session's time
/// was changed (LOG-12); a heading for screen readers.
class _SessionLabel extends StatelessWidget {
  const _SessionLabel({required this.changedText});

  final String? changedText;

  @override
  Widget build(BuildContext context) {
    final changed = changedText;
    return Semantics(
      header: true,
      child: Text(
        (changed == null ? Strings.thisSession : Strings.thisSessionAt(changed))
            .toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.text.sectionLabel,
      ),
    );
  }
}

/// The Log screen's bottom bar: rest timer and Finish exercise (LOG-6).
/// Opened from a routine or its run, Finish goes on to the next exercise
/// to do (ROUT-18); the run's position is in the header since sprint 5
/// (LOG-2 (sprint 5), `RunTitle`).
class LogBottomBar extends ConsumerWidget {
  const LogBottomBar({
    super.key,
    required this.exerciseId,
    this.fromRun = false,
  });

  final String exerciseId;
  final bool fromRun;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(draftProvider(exerciseId)).value;
    final canFinish = draft != null && draft.sets.isNotEmpty;
    return BottomActionBar(
      top: 12,
      bottom: 20,
      children: [
        const RestAlertHint(),
        RestTimerBar(exerciseId: exerciseId),
        const SizedBox(height: AppSpace.sm),
        AppButton(
          kind: AppButtonKind.accentOutline,
          label: Strings.finishExercise,
          onPressed: canFinish
              ? () async {
                  if (!ref.read(holdProvider.notifier).releaseForFinish([
                    exerciseId,
                  ])) {
                    unawaited(context.push<void>(Routes.stopwatch));
                    return;
                  }
                  await finishEntry(ref, draft.entry.id);
                  // TIMER-11: Finish exercise stops the timer (N13).
                  ref.read(restTimerProvider.notifier).reset();
                  if (!context.mounted) return;
                  if (fromRun) {
                    await continueRunAfterFinish(GoRouter.of(context), ref);
                  } else {
                    context.go(Routes.home);
                  }
                }
              : null,
        ),
      ],
    );
  }
}

/// TIMER-7: while a timer runs, a short line explains limited background
/// alerts; "may be late" opens the Alarms & reminders setting. Hidden
/// otherwise, so the bar keeps its drawn size.
class RestAlertHint extends ConsumerWidget {
  const RestAlertHint({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(timerAlertStatusProvider);
    final timer = ref.watch(restTimerProvider);
    final now = ref.watch(clockProvider).now().millisecondsSinceEpoch;
    final hint = TimerAlerts.hint(
      asked: status.asked,
      notificationsAllowed: status.notificationsAllowed,
      exactAllowed: status.exactAllowed,
    );
    if (hint == null || !timer.isTicking(now)) return const SizedBox.shrink();
    final text = Text(
      hint == TimerAlertHint.off
          ? Strings.alertsOffHint
          : Strings.alertsLateHint,
      style: context.text.hint,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      child: hint == TimerAlertHint.off
          ? text
          : Semantics(
              button: true,
              child: InkWell(
                onTap: () =>
                    ref.read(timerAlertStatusProvider.notifier).requestExact(),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSize.minTouch,
                  ),
                  child: Align(alignment: Alignment.centerLeft, child: text),
                ),
              ),
            ),
    );
  }
}
