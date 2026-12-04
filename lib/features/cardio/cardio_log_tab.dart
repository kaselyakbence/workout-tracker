import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/services/finish_entry.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/cardio.dart';
import '../../domain/cardio_intervals.dart';
import '../../domain/log_rules.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories.dart';
import '../../domain/typed_time.dart';
import '../../domain/unusual_values.dart';
import '../../shared/cardio_text.dart';
import '../../shared/date_time_modal.dart';
import '../../shared/widgets/animated_rows.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/date_time_button.dart';
import '../../shared/widgets/set_row.dart';
import '../../shared/widgets/stepper_card.dart';
import '../../shared/widgets/typed_time_dialog.dart';
import '../../shared/widgets/warning_line.dart';
import '../logging/note_button.dart';
import '../logging/note_sheet.dart';
import '../routines/run_flow.dart';
import '../warnings/unusual_warnings.dart';
import 'cardio_providers.dart';
import 'cardio_value_dialog.dart';
import 'whole_session_sheet.dart';

/// The cardio Log screen's state (CARDIO-5 to CARDIO-7, INT-2 to INT-5,
/// INT-10), shared by the Log tab and its bottom bar.
///
/// The cards hold the interval being entered ([card]); Add interval puts
/// it in [intervals] and keeps the cards as they are, so the next one is
/// prefilled from it (INT-3). The draft is written on every change: the
/// intervals added so far, or, before the first one, the cards while their
/// duration is at least 1 second (CARDIO-7); with neither it is deleted.
/// Writes run one after another and always save the latest state, so fast
/// taps coalesce. (React analogy: a small store passed to two components.)
class CardioLogController extends ChangeNotifier {
  CardioLogController(this.exerciseId, this._entries, this._fields, this._now) {
    unawaited(_load());
  }

  final String exerciseId;
  final EntryRepository _entries;
  final CardioFieldRepository _fields;
  final ZonedInstant Function() _now;

  bool loaded = false;

  /// The activity's fields as last read (hidden included).
  List<CardioField> fields = const [];

  /// The interval on the cards.
  CardioInterval card = const CardioInterval(durationSeconds: 0);

  /// The intervals added so far (INT-3).
  List<CardioInterval> intervals = const [];

  /// One stable key per interval, for the rows' animation.
  List<int> intervalKeys = const [];
  int _nextKey = 0;

  /// The interval loaded into the cards by its pencil; the button reads
  /// Save interval N (INT-3).
  int? editingIndex;

  /// Whole-session values a draft already holds (kept for the sheet).
  Map<String, double> sessionValues = const {};

  /// The session note (LOG-1 (sprint 5)); written with the draft.
  String? notes;

  /// The draft as last read or written; `null` without one.
  EntryDetail? draft;

  /// The time picked before a draft exists; `null` while unchanged, so the
  /// first save stamps the draft with "now" (A58, as LOG-12).
  ZonedInstant? pickedAt;

  Future<void> _writes = Future.value();
  bool _disposed = false;

  /// Set by Finish: nothing more is written, so a second tap cannot log
  /// the session twice.
  bool _finishing = false;

  /// The activity's unusual-value reference (WARN-4: the median total
  /// duration of its last finished sessions); kept current by the screen.
  UnusualReference? reference;

  /// Finish was tapped on an unusual total without the sheet: the line
  /// and Finish anyway show until the total is usual again (WARN-7).
  bool _finishWarned = false;

  /// The total WARN-7 checks (INT-4: the list, or the cards without one).
  int get finishTotal => CardioIntervalLog.finishTotal(intervals, card);

  /// The unusual total, or `null` (WARN-7: the total, never one interval).
  UnusualWarning? get totalWarning => UnusualValues.check(
    finishTotal.toDouble(),
    reference,
    UnusualKind.duration,
  );

  /// The warning on the Log after Finish session (board 117), or `null`.
  UnusualWarning? get finishWarning => _finishWarned ? totalWarning : null;

  /// The fields of the whole-session sheet (INT-5); none skips it.
  List<CardioField> get sessionFields =>
      CardioIntervalLog.sessionFields(fields);

  /// Finish session tapped without the sheet (WARN-7): `true` to finish
  /// now; `false` when the total is unusual and this tap only showed the
  /// warning (the next one, Finish anyway, finishes).
  bool confirmFinish() {
    if (_finishWarned || totalWarning == null) return true;
    _finishWarned = true;
    notifyListeners();
    return false;
  }

  Future<void> _load() async {
    final draft = await _entries.draftFor(exerciseId);
    final last = await _entries.lastFinishedCardio(exerciseId);
    final fields = await _fields.fields(exerciseId);
    if (_disposed) return;
    this.fields = fields;
    this.draft = draft;
    final data = draft?.cardio;
    card = CardioIntervalLog.prefill(fields: fields, draft: data, last: last);
    intervals = CardioIntervalLog.draftIntervals(data);
    intervalKeys = [for (final _ in intervals) _nextKey++];
    sessionValues = CardioIntervalLog.draftSessionValues(data, fields);
    notes = draft?.entry.notes;
    loaded = true;
    notifyListeners();
  }

  /// The fields changed (Edit cardio activity): the cards follow.
  void fieldsChanged(List<CardioField> next) {
    if (!loaded) return;
    fields = next;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  /// Applies [change] to the cards and saves (CARDIO-7).
  void updateCard(CardioInterval Function(CardioInterval c) change) {
    card = change(card);
    _changed();
  }

  void setValue(String fieldId, double? stored) => updateCard(
    (c) => CardioInterval(
      durationSeconds: c.durationSeconds,
      values: {
        for (final e in c.values.entries)
          if (e.key != fieldId) e.key: e.value,
        fieldId: ?stored,
      },
    ),
  );

  void setDuration(int seconds) => updateCard(
    (c) => CardioInterval(durationSeconds: seconds, values: c.values),
  );

  void _changed() {
    // WARN-2: back to a usual total, the line and Finish anyway go.
    if (_finishWarned && totalWarning == null) _finishWarned = false;
    notifyListeners();
    _save();
  }

  bool get canAdd =>
      loaded &&
      !_finishing &&
      CardioIntervalLog.canAdd(intervals, card, replacing: editingIndex);

  /// Add interval, or Save interval N while one is edited (INT-3). The
  /// cards keep their values: the next interval is prefilled from them.
  void addInterval() {
    if (!canAdd) return;
    final interval = CardioIntervalLog.toInterval(card, fields);
    final i = editingIndex;
    if (i == null) {
      intervals = [...intervals, interval];
      intervalKeys = [...intervalKeys, _nextKey++];
    } else {
      intervals = [...intervals]..[i] = interval;
      editingIndex = null;
    }
    _changed();
  }

  /// The pencil: the interval goes into the cards (INT-3).
  void editInterval(int index) {
    if (index >= intervals.length) return;
    editingIndex = index;
    card = intervals[index];
    notifyListeners();
  }

  /// The ×: the interval is removed (INT-3).
  void removeInterval(int index) {
    if (index >= intervals.length) return;
    intervals = [...intervals]..removeAt(index);
    intervalKeys = [...intervalKeys]..removeAt(index);
    final e = editingIndex;
    if (e != null) editingIndex = e == index ? null : (e > index ? e - 1 : e);
    _changed();
  }

  void _save() {
    if (_finishing) return;
    _writes = _writes.then((_) => _write()).catchError((Object _) {});
  }

  Future<void> _write() async {
    final data = CardioIntervalLog.toSave(
      intervals: intervals,
      card: card,
      sessionValues: sessionValues,
      fields: fields,
    );
    await _writeData(data);
  }

  Future<void> _writeData(CardioData? data) async {
    if (data == null) {
      final existing = await _entries.draftFor(exerciseId);
      if (existing != null) await _entries.discardDraft(existing.entry.id);
      draft = null;
    } else {
      draft = await _entries.saveCardioDraft(
        exerciseId: exerciseId,
        data: data,
        performedAt: draft?.entry.performedAt ?? pickedAt ?? _now(),
        notes: notes,
      );
    }
    notifyListeners();
  }

  /// The note button (LOG-1 (sprint 5)): the note goes to the draft, or
  /// waits for the first save when there is none yet.
  Future<void> editNote(BuildContext context) async {
    final note = await showNoteSheet(context, note: notes);
    if (note == null) return;
    final t = note.trim();
    notes = t.isEmpty ? null : t;
    notifyListeners();
    final d = draft;
    if (d == null) {
      _save();
    } else {
      final text = note;
      _writes = _writes
          .then((_) => _entries.setDraftNotes(d.entry.id, text))
          .catchError((Object _) {});
    }
  }

  /// The date/time button (LOG-11, LOG-12), as on the strength Log screen.
  Future<void> openDateTime(BuildContext context) async {
    final now = _now();
    final d = draft;
    if (d == null) {
      final picked = await showDateTimeModal(
        context,
        initial: pickedAt ?? now,
        resetTo: now,
        referenceMillis: now.utcMillis,
      );
      if (picked == null) return;
      pickedAt = LogRules.isTimeChanged(picked, now.utcMillis) ? picked : null;
      notifyListeners();
      return;
    }
    final created = d.entry.createdAtMillis;
    final picked = await showDateTimeModal(
      context,
      initial: d.entry.performedAt,
      resetTo: ZonedInstant.fromDateTime(
        DateTime.fromMillisecondsSinceEpoch(created),
      ),
      referenceMillis: created,
      hasStart: true,
    );
    if (picked == null || picked == d.entry.performedAt) return;
    _writes = _writes.then((_) async {
      await _entries.setDraftPerformedAt(d.entry.id, picked);
      draft = await _entries.draftFor(exerciseId);
      notifyListeners();
    });
    await _writes;
  }

  /// The session time to mark as changed (LOG-12), or `null`.
  ZonedInstant? get changedAt => LogRules.changedAt(
    draftPerformedAt: draft?.entry.performedAt,
    draftCreatedAtMillis: draft?.entry.createdAtMillis,
    pickedAt: pickedAt,
  );

  /// INT-4: a list, or a duration on the cards.
  bool get canFinish =>
      loaded &&
      !_finishing &&
      CardioIntervalLog.toFinish(intervals, card, fields) != null;

  /// Saves the finished session as the draft (the intervals of INT-4 and
  /// [wholeSession], the sheet's values) and returns its id for Finish;
  /// `null` when there is nothing to finish.
  Future<String?> saveForFinish(Map<String, double> wholeSession) async {
    final list = CardioIntervalLog.toFinish(intervals, card, fields);
    if (!loaded || _finishing || list == null) return null;
    _finishing = true;
    notifyListeners();
    final data = CardioIntervalLog.finished(list, wholeSession);
    _writes = _writes.then((_) => _writeData(data)).catchError((Object _) {});
    await _writes;
    return draft?.entry.id;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// The cardio Log tab (boards 155 to 157, INT-2, INT-3): a card for the
/// Duration and for each per-interval field, two to a row; Add interval
/// with the date button; THIS SESSION with the count and total, the note
/// button, and the interval rows. No rest timer (INT-11).
class CardioLogTab extends ConsumerWidget {
  const CardioLogTab({super.key, required this.controller});

  final CardioLogController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Edit cardio activity changes the cards (fields turned on or off).
    ref.listen(
      cardioFieldsProvider(controller.exerciseId),
      (_, next) => controller.fieldsChanged(next.value ?? const []),
    );
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.loaded) return const SizedBox.shrink();
        final t = context.tokens;
        final text = context.text;
        final cardio = ref.watch(cardioTextProvider);
        final cards = <Widget>[
          _DurationCard(controller: controller),
          for (final f in CardioIntervalLog.cardFields(controller.fields))
            _FieldCard(field: f, controller: controller),
        ];
        final intervals = controller.intervals;
        final editing = controller.editingIndex;
        final dates = ref.watch(dateFormatterProvider);
        final changedAt = controller.changedAt;
        final changedText = changedAt == null
            ? null
            : dates.dayMonthTime(
                changedAt,
                force24h: MediaQuery.alwaysUse24HourFormatOf(context),
              );
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            14,
            AppSpace.screen,
            AppSpace.xxl,
          ),
          children: [
            for (var i = 0; i < cards.length; i += 2) ...[
              if (i > 0) const SizedBox(height: AppSpace.md),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cards[i]),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: i + 1 < cards.length
                          ? cards[i + 1]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
            // WARN-7 (board 117): the line under the cards.
            if (controller.finishWarning case final warning?) ...[
              const SizedBox(height: AppSpace.md),
              WarningLine(
                unusualMessage(
                  warning,
                  UnusualKind.duration,
                  numbers: ref.watch(numberFormatterProvider),
                  unit: ref.watch(currentSettingsProvider).weightUnit,
                ),
              ),
            ],
            const SizedBox(height: AppSpace.md),
            Row(
              children: [
                Expanded(
                  child: AppButton.primary(
                    label: editing == null
                        ? Strings.addInterval
                        : Strings.saveInterval(editing + 1),
                    onPressed: controller.canAdd
                        ? controller.addInterval
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                DateTimeButton(
                  changed: changedText != null,
                  semanticLabel: Strings.changeDateTime,
                  semanticValue: changedText == null
                      ? null
                      : Strings.sessionTimeChanged(changedText),
                  onPressed: () => controller.openDateTime(context),
                ),
              ],
            ),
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
                        Flexible(
                          child: Semantics(
                            header: true,
                            child: Text(
                              (changedText == null
                                      ? Strings.thisSession
                                      : Strings.thisSessionAt(changedText))
                                  .toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.sectionLabel,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          Strings.intervalsSummary(
                            intervals.length,
                            CardioDuration.format(
                              CardioIntervalLog.total(intervals),
                            ),
                          ),
                          style: text.hint,
                        ),
                      ],
                    ),
                  ),
                  // Markup: margin-right -8, so the icon lines up with the
                  // rows' buttons.
                  Transform.translate(
                    offset: const Offset(AppSpace.xs, 0),
                    child: NoteButton(
                      hasNote: controller.notes != null,
                      onPressed: () => controller.editNote(context),
                    ),
                  ),
                ],
              ),
            ),
            if (intervals.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 18, 4, 0),
                child: Text(
                  Strings.noIntervalsBody,
                  style: text.paragraph.copyWith(color: t.muted),
                ),
              )
            else
              AnimatedRows(
                // Each item carries its own interval: a removed row is
                // still drawn while it collapses, after the list shrank.
                items: [
                  for (var i = 0; i < intervals.length; i++)
                    (i: i, key: controller.intervalKeys[i], iv: intervals[i]),
                ],
                keyOf: (r) => r.key,
                builder: (context, r, arriving) => SetRow(
                  number: r.i + 1,
                  text: cardio.intervalRow(r.iv, controller.fields),
                  editing: r.i == editing,
                  editLabel: Strings.editInterval(r.i + 1),
                  onEdit: () => controller.editInterval(r.i),
                  removeLabel: Strings.removeInterval(r.i + 1),
                  onRemove: () => controller.removeInterval(r.i),
                  arriving: arriving,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The value size on the interval cards (boards 155 to 157).
const _valueSize = 36.0;

/// The Duration card (board 155): a stepper card, minus and plus by one
/// minute, the value typed in the pop-up (POP-5).
class _DurationCard extends StatelessWidget {
  const _DurationCard({required this.controller});

  final CardioLogController controller;

  Future<void> _type(BuildContext context) async {
    final seconds = await showTypedTimeDialog(
      context: context,
      title: Strings.fieldDuration,
      note: Strings.durationNote,
      initialSeconds: controller.card.durationSeconds,
      kind: TypedTimeKind.duration,
    );
    if (seconds != null) controller.setDuration(seconds);
  }

  @override
  Widget build(BuildContext context) {
    final seconds = controller.card.durationSeconds;
    final shown = CardioDuration.format(seconds);
    // WARN-2: the card holds the total while the list is empty.
    final warned =
        controller.finishWarning != null && controller.intervals.isEmpty;
    return StepperCard(
      label: Strings.fieldDuration,
      value: shown,
      valueSize: _valueSize,
      dimmed: seconds == 0,
      warned: warned,
      decreaseLabel: Strings.decreaseDuration,
      increaseLabel: Strings.increaseDuration,
      valueSemanticLabel: Strings.typeValue('${Strings.fieldDuration} $shown'),
      onDecrease: () => controller.updateCard(
        (c) => CardioInterval(
          durationSeconds: CardioDuration.step(c.durationSeconds, -1),
          values: c.values,
        ),
      ),
      onIncrease: () => controller.updateCard(
        (c) => CardioInterval(
          durationSeconds: CardioDuration.step(c.durationSeconds, 1),
          values: c.values,
        ),
      ),
      onTapValue: () => _type(context),
    );
  }
}

/// One per-interval field's card (board 155): "Level", the value (`–`
/// when empty) and minus/plus by the field's step.
class _FieldCard extends ConsumerWidget {
  const _FieldCard({required this.field, required this.controller});

  final CardioField field;
  final CardioLogController controller;

  Future<void> _type(BuildContext context, CardioText cardio) async {
    final stored = controller.card.values[field.id];
    final typed = await showCardioValueDialog<({double? value})>(
      context: context,
      title: cardio.label(field),
      initialText: stored == null ? '' : cardio.number(field, stored),
      hint: Strings.fieldValueClearHint,
      allowed: RegExp(CardioLog.allowedChars(field)),
      keyboardType: TextInputType.numberWithOptions(
        decimal: !CardioLog.isWholeNumber(field),
      ),
      parse: (text) {
        final r = CardioLog.parseValue(field, text);
        if (r.error != null) return (result: null, error: r.error);
        return (result: (value: r.value), error: null);
      },
    );
    if (typed == null) return;
    final shown = typed.value;
    controller.setValue(
      field.id,
      shown == null
          ? null
          : CardioUnits.toStored(field, shown, cardio.distance),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardio = ref.watch(cardioTextProvider);
    final stored = controller.card.values[field.id];
    final shown = stored == null
        ? Strings.noValue
        : cardio.number(field, stored);
    final name = cardio.name(field);
    void step(int delta) => controller.setValue(
      field.id,
      CardioLog.stepValue(
        field,
        controller.card.values[field.id],
        delta,
        cardio.distance,
      ),
    );
    return StepperCard(
      label: cardio.label(field),
      value: shown,
      valueSize: _valueSize,
      dimmed: stored == null,
      decreaseLabel: Strings.decreaseField(name),
      increaseLabel: Strings.increaseField(name),
      valueSemanticLabel: Strings.typeValue('${cardio.label(field)} $shown'),
      onDecrease: stored == null ? null : () => step(-1),
      onIncrease: () => step(1),
      onTapValue: () => _type(context, cardio),
    );
  }
}

/// The cardio bottom bar (boards 155 to 157): Finish session. Opened from
/// a run, Finish goes on to the next item (CARDIO-12).
class CardioBottomBar extends ConsumerWidget {
  const CardioBottomBar({
    super.key,
    required this.controller,
    this.fromRun = false,
  });

  final CardioLogController controller;
  final bool fromRun;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => BottomActionBar(
        top: 12,
        bottom: 20,
        children: [
          AppButton(
            kind: controller.finishWarning == null
                ? AppButtonKind.accentOutline
                : AppButtonKind.warning,
            label: controller.finishWarning == null
                ? Strings.finishSession
                : Strings.finishAnyway,
            onPressed: controller.canFinish
                ? () => _finish(context, ref)
                : null,
          ),
        ],
      ),
    );
  }

  /// INT-4, INT-5, WARN-7: with whole-session fields the sheet asks for
  /// them (and carries the warning); without, an unusual total warns on
  /// the Log first.
  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    final Map<String, double> wholeSession;
    final sessionFields = controller.sessionFields;
    if (sessionFields.isEmpty) {
      if (!controller.confirmFinish()) return;
      wholeSession = controller.sessionValues;
    } else {
      final list = CardioIntervalLog.toFinish(
        controller.intervals,
        controller.card,
        controller.fields,
      );
      if (list == null) return;
      final values = await showWholeSessionSheet(
        context,
        fields: sessionFields,
        intervals: list.length,
        totalSeconds: CardioIntervalLog.total(list),
        initial: controller.sessionValues,
        warning: controller.totalWarning,
      );
      if (values == null) return;
      wholeSession = values;
    }
    final id = await controller.saveForFinish(wholeSession);
    if (id == null) return;
    // Every way of finishing goes through finishEntry (streak banner).
    await finishEntry(ref, id);
    if (fromRun) {
      await continueRunAfterFinish(router, ref, controller.exerciseId);
    } else {
      router.go(Routes.home);
    }
  }
}

/// Creates the controller with the app's repositories and clock.
/// The clock is read once, so writes still pending after the screen
/// closes never touch a disposed `ref`.
CardioLogController cardioLogController(WidgetRef ref, String exerciseId) {
  final clock = ref.read(clockProvider);
  return CardioLogController(
    exerciseId,
    ref.read(entryRepositoryProvider),
    ref.read(cardioFieldRepositoryProvider),
    () => ZonedInstant.fromDateTime(clock.now()),
  );
}
