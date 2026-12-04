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
import '../../domain/log_rules.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories.dart';
import '../../domain/typed_time.dart';
import '../../domain/unusual_values.dart';
import '../../shared/cardio_text.dart';
import '../../shared/date_time_modal.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/date_time_button.dart';
import '../../shared/widgets/notes_field.dart';
import '../../shared/widgets/stepper_card.dart';
import '../../shared/widgets/typed_time_dialog.dart';
import '../../shared/widgets/warning_line.dart';
import '../routines/run_flow.dart';
import '../warnings/unusual_warnings.dart';
import 'cardio_providers.dart';
import 'cardio_value_dialog.dart';

/// The cardio Log screen's state (CARDIO-5 to CARDIO-7), shared by the Log
/// tab and its bottom bar.
///
/// The values open as the draft, else the last finished session (prefill,
/// CARDIO-6). Every change is written to the activity's draft while the
/// duration is at least 1 second (CARDIO-7); bringing it back to 0 deletes
/// the draft (DECISIONS T8). Writes run one after another and always save
/// the latest values, so fast taps coalesce.
/// (React analogy: a small store passed to two components.)
class CardioLogController extends ChangeNotifier {
  CardioLogController(this.exerciseId, this._entries, this._fields, this._now) {
    unawaited(_load());
  }

  final String exerciseId;
  final EntryRepository _entries;
  final CardioFieldRepository _fields;
  final ZonedInstant Function() _now;

  bool loaded = false;
  CardioData values = const CardioData(durationSeconds: 0);

  /// The draft as last read or written; `null` without one.
  EntryDetail? draft;

  /// The time picked before a draft exists; `null` while unchanged, so the
  /// first save stamps the draft with "now" (A58, as LOG-12).
  ZonedInstant? pickedAt;
  final notes = TextEditingController();

  Future<void> _writes = Future.value();
  Timer? _notesDebounce;
  bool _disposed = false;

  /// Set by Finish exercise: nothing more is written, so a second tap
  /// cannot log the session twice.
  bool _finishing = false;

  /// The activity's unusual-value reference (WARN-4: the median total
  /// duration of its last finished sessions); kept current by the screen.
  UnusualReference? reference;

  /// Finish was tapped on an unusual total: the line and Finish anyway
  /// show until the duration is usual again (WARN-7).
  bool _finishWarned = false;

  UnusualWarning? get _durationWarning => UnusualValues.check(
    values.durationSeconds.toDouble(),
    reference,
    UnusualKind.duration,
  );

  /// The warning on the Log after Finish session (board 117), or `null`.
  UnusualWarning? get finishWarning => _finishWarned ? _durationWarning : null;

  /// Finish session tapped (WARN-7): `true` to finish now; `false` when the
  /// total is unusual and this tap only showed the warning (the next one,
  /// Finish anyway, finishes).
  bool confirmFinish() {
    if (_finishWarned || _durationWarning == null) return true;
    _finishWarned = true;
    notifyListeners();
    return false;
  }

  Future<void> _load() async {
    final draft = await _entries.draftFor(exerciseId);
    final last = await _entries.lastFinishedCardio(exerciseId);
    final fields = await _fields.fields(exerciseId);
    if (_disposed) return;
    this.draft = draft;
    values = CardioLog.prefill(
      fields: fields,
      draft: draft?.cardio,
      last: last,
    );
    notes.text = draft?.entry.notes ?? '';
    loaded = true;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  /// Applies [change] to the current values and saves them (CARDIO-7).
  void update(CardioData Function(CardioData v) change) {
    values = change(values);
    // WARN-2: back to a usual value, the line and Finish anyway go.
    if (_finishWarned && _durationWarning == null) _finishWarned = false;
    notifyListeners();
    _save();
  }

  void setValue(String fieldId, double? stored) => update(
    (v) => CardioData(
      durationSeconds: v.durationSeconds,
      values: {
        for (final e in v.values.entries)
          if (e.key != fieldId) e.key: e.value,
        fieldId: ?stored,
      },
    ),
  );

  void setDuration(int seconds) =>
      update((v) => CardioData(durationSeconds: seconds, values: v.values));

  void _save() {
    if (_finishing) return;
    _writes = _writes.then((_) => _write()).catchError((Object _) {});
  }

  Future<void> _write() async {
    final fields = await _fields.fields(exerciseId);
    final data = CardioLog.toSave(values, fields);
    if (data == null) {
      final existing = await _entries.draftFor(exerciseId);
      if (existing != null) await _entries.discardDraft(existing.entry.id);
      draft = null;
    } else {
      draft = await _entries.saveCardioDraft(
        exerciseId: exerciseId,
        data: data,
        performedAt: draft?.entry.performedAt ?? pickedAt ?? _now(),
        notes: notes.text,
      );
    }
    notifyListeners();
  }

  /// Notes go to the draft (debounced); without one, they create it when
  /// the duration allows (every change is saved, CARDIO-7).
  void notesChanged() {
    _notesDebounce?.cancel();
    _notesDebounce = Timer(const Duration(milliseconds: 400), _flushNotes);
  }

  void _flushNotes() {
    final d = draft;
    if (d == null) {
      _save();
    } else {
      final text = notes.text;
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

  bool get canFinish =>
      loaded && !_finishing && CardioLog.canFinish(values.durationSeconds);

  /// Saves the current values as the draft and returns its id for Finish
  /// exercise; `null` under one second.
  Future<String?> saveForFinish() async {
    _notesDebounce?.cancel();
    if (!canFinish) return null;
    _save();
    _finishing = true;
    notifyListeners();
    await _writes;
    final d = draft;
    if (d != null && d.entry.notes != _normalized(notes.text)) {
      await _entries.setDraftNotes(d.entry.id, notes.text);
    }
    return d?.entry.id;
  }

  static String? _normalized(String text) {
    final t = text.trim();
    return t.isEmpty ? null : t;
  }

  @override
  void dispose() {
    if (_notesDebounce?.isActive ?? false) {
      _notesDebounce!.cancel();
      _flushNotes();
    }
    _disposed = true;
    notes.dispose();
    super.dispose();
  }
}

/// The cardio Log tab (wireframe 29, CARDIO-5): the Duration card, one
/// stepper card per visible field in two columns, and the notes field.
/// No rest timer, no Add button, no set list.
class CardioLogTab extends ConsumerWidget {
  const CardioLogTab({super.key, required this.controller});

  final CardioLogController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fields = ref.watch(cardioFieldsProvider(controller.exerciseId)).value;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.loaded || fields == null) {
          return const SizedBox.shrink();
        }
        final visible = [
          for (final f in fields)
            if (!f.hidden) f,
        ];
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            14,
            AppSpace.screen,
            AppSpace.xxl,
          ),
          children: [
            _DurationCard(controller: controller),
            // WARN-7 (board 117): the line under the Duration card.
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
            for (var i = 0; i < visible.length; i += 2) ...[
              const SizedBox(height: AppSpace.md),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _FieldCard(
                        field: visible[i],
                        controller: controller,
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: i + 1 < visible.length
                          ? _FieldCard(
                              field: visible[i + 1],
                              controller: controller,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpace.md),
            NotesField(
              controller: controller.notes,
              onChanged: (_) => controller.notesChanged(),
            ),
          ],
        );
      },
    );
  }
}

/// The compact Duration card (wireframe 29): "Duration" over the mono 38
/// value at the left, minus/plus (52 × 48, one minute) at the right.
class _DurationCard extends StatelessWidget {
  const _DurationCard({required this.controller});

  final CardioLogController controller;

  /// POP-5 (board 153): the typed-time pop-up, minutes above 59.
  Future<void> _type(BuildContext context) async {
    final seconds = await showTypedTimeDialog(
      context: context,
      title: Strings.fieldDuration,
      note: Strings.durationNote,
      initialSeconds: controller.values.durationSeconds,
      kind: TypedTimeKind.duration,
    );
    if (seconds != null) controller.setDuration(seconds);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final seconds = controller.values.durationSeconds;
    final shown = CardioDuration.format(seconds);
    // WARN-2: a 2 dp coral outline, the padding 1 less to keep the size.
    final warned = controller.finishWarning != null;
    return Container(
      padding: warned
          ? const EdgeInsets.symmetric(horizontal: 13, vertical: 11)
          : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: warned
            ? Border.all(color: t.warning, width: AppSize.warnedField)
            : Border.all(color: t.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: Strings.typeValue('${Strings.fieldDuration} $shown'),
              onTap: () => _type(context),
              excludeSemantics: true,
              child: InkWell(
                onTap: () => _type(context),
                borderRadius: BorderRadius.circular(AppRadius.iconButton),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Strings.fieldDuration, style: text.fieldLabel),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        shown,
                        maxLines: 1,
                        style: text.stepperValue.copyWith(
                          fontSize: _valueSize,
                          color: warned
                              ? t.warning
                              : seconds == 0
                              ? t.border2
                              : t.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          _OutlinedStep(
            icon: AppIcons.minus,
            label: Strings.decreaseDuration,
            onPressed: () => controller.update(
              (v) => CardioData(
                durationSeconds: CardioDuration.step(v.durationSeconds, -1),
                values: v.values,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          _OutlinedStep(
            icon: AppIcons.plus,
            label: Strings.increaseDuration,
            onPressed: () => controller.update(
              (v) => CardioData(
                durationSeconds: CardioDuration.step(v.durationSeconds, 1),
                values: v.values,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Wireframe 29's value size on the cardio cards.
const _valueSize = 38.0;

/// A 52 × 48 outlined step button (the Duration card).
class _OutlinedStep extends StatelessWidget {
  const _OutlinedStep({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.iconButton),
      side: BorderSide(color: t.border2),
    );
    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onPressed,
          child: SizedBox(
            width: 52,
            height: 48,
            child: Center(
              child: AppIcon(icon, size: 20, strokeWidth: 2.2, color: t.text),
            ),
          ),
        ),
      ),
    );
  }
}

/// One field's stepper card (wireframe 29): "Calories (kcal)", the value
/// (`–` when empty) and minus/plus by the field's step.
class _FieldCard extends ConsumerWidget {
  const _FieldCard({required this.field, required this.controller});

  final CardioField field;
  final CardioLogController controller;

  Future<void> _type(BuildContext context, CardioText cardio) async {
    final stored = controller.values.values[field.id];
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
    final stored = controller.values.values[field.id];
    final shown = stored == null
        ? Strings.noValue
        : cardio.number(field, stored);
    final name = cardio.name(field);
    void step(int delta) => controller.setValue(
      field.id,
      CardioLog.stepValue(
        field,
        controller.values.values[field.id],
        delta,
        cardio.distance,
      ),
    );
    return StepperCard(
      label: cardio.label(field),
      value: shown,
      valueSize: _valueSize,
      valuePadding: const EdgeInsets.fromLTRB(0, 6, 0, 10),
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

/// The cardio bottom bar (wireframe 29, CARDIO-5): Finish exercise and
/// the date/time button. Opened from a run it starts with the
/// previous/next strip and Finish goes on to the next item (CARDIO-12).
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
      builder: (context, _) {
        final dates = ref.watch(dateFormatterProvider);
        final changedAt = controller.changedAt;
        final changedText = changedAt == null
            ? null
            : dates.dayMonthTime(
                changedAt,
                force24h: MediaQuery.alwaysUse24HourFormatOf(context),
              );
        return BottomActionBar(
          top: 12,
          bottom: 20,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppButton(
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
                ),
                const SizedBox(width: AppSpace.sm),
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
          ],
        );
      },
    );
  }

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    if (!controller.confirmFinish()) return;
    final id = await controller.saveForFinish();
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
