import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/cardio.dart';
import '../../domain/models/models.dart';
import '../../domain/unusual_values.dart';
import '../../shared/cardio_text.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/warning_line.dart';
import '../warnings/unusual_warnings.dart';

/// The "Whole session" sheet after Finish session (boards 158, 159;
/// INT-5): "3 intervals · 13:00 total", one field per whole-session field
/// ([initial] fills them, an empty one stays empty), the WARN-7 line and
/// Save anyway for an unusual total, Cancel (nothing saved) and Save
/// session. Returns the values (stored units), or `null` on Cancel.
Future<Map<String, double>?> showWholeSessionSheet(
  BuildContext context, {
  required List<CardioField> fields,
  required int intervals,
  required int totalSeconds,
  required Map<String, double> initial,
  UnusualWarning? warning,
}) => showAppBottomSheet<Map<String, double>>(
  context: context,
  title: Strings.wholeSession,
  titleGap: 4,
  handleGap: 16,
  builder: (_) => _WholeSessionBody(
    fields: fields,
    intervals: intervals,
    totalSeconds: totalSeconds,
    initial: initial,
    warning: warning,
  ),
);

class _WholeSessionBody extends ConsumerStatefulWidget {
  const _WholeSessionBody({
    required this.fields,
    required this.intervals,
    required this.totalSeconds,
    required this.initial,
    required this.warning,
  });

  final List<CardioField> fields;
  final int intervals;
  final int totalSeconds;
  final Map<String, double> initial;
  final UnusualWarning? warning;

  @override
  ConsumerState<_WholeSessionBody> createState() => _WholeSessionBodyState();
}

class _WholeSessionBodyState extends ConsumerState<_WholeSessionBody> {
  final _controllers = <String, TextEditingController>{};
  final _initialText = <String, String>{};
  final _errors = <String, String>{};

  @override
  void initState() {
    super.initState();
    final cardio = ref.read(cardioTextProvider);
    for (final f in widget.fields) {
      final v = widget.initial[f.id];
      final text = v == null ? '' : cardio.number(f, v);
      _initialText[f.id] = text;
      _controllers[f.id] = TextEditingController(text: text);
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final distance = ref.read(currentSettingsProvider).distanceUnit;
    final values = <String, double>{};
    final errors = <String, String>{};
    for (final f in widget.fields) {
      final text = _controllers[f.id]!.text;
      // An untouched value keeps its exact stored number (UNIT-7).
      if (text.trim() == _initialText[f.id]!.trim()) {
        if (widget.initial[f.id] case final v?) values[f.id] = v;
        continue;
      }
      final r = CardioLog.parseValue(f, text);
      if (r.error != null) {
        errors[f.id] = Strings.numberError(r.error!);
      } else if (r.value != null) {
        values[f.id] = CardioUnits.toStored(f, r.value!, distance);
      }
    }
    if (errors.isNotEmpty) {
      setState(
        () => _errors
          ..clear()
          ..addAll(errors),
      );
      return;
    }
    Navigator.of(context).pop(values);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final cardio = ref.watch(cardioTextProvider);
    final warning = widget.warning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          Strings.wholeSessionSubtitle(
            widget.intervals,
            CardioDuration.format(widget.totalSeconds),
          ),
          style: text.smallNote.copyWith(color: t.muted),
        ),
        for (final f in widget.fields) ...[
          const SizedBox(height: 14),
          AppTextField(
            label: cardio.label(f),
            controller: _controllers[f.id]!,
            sunken: true,
            error: _errors[f.id],
            style: text.monoValue.copyWith(color: t.text),
            textInputAction: f == widget.fields.last
                ? TextInputAction.done
                : TextInputAction.next,
            keyboardType: TextInputType.numberWithOptions(
              decimal: !CardioLog.isWholeNumber(f),
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                RegExp(CardioLog.allowedChars(f)),
              ),
            ],
            onChanged: (_) => setState(() => _errors.remove(f.id)),
          ),
        ],
        const SizedBox(height: AppSpace.sm),
        Text(Strings.wholeSessionNote, style: text.hint),
        if (warning != null) ...[
          const SizedBox(height: AppSpace.md),
          WarningLine(
            unusualMessage(
              warning,
              UnusualKind.duration,
              numbers: ref.watch(numberFormatterProvider),
              unit: ref.watch(currentSettingsProvider).weightUnit,
              cardioTotal: true,
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: AppButton.secondary(
                label: Strings.cancel,
                expand: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                kind: warning == null
                    ? AppButtonKind.primary
                    : AppButtonKind.warning,
                label: warning == null
                    ? Strings.saveSession
                    : Strings.saveAnyway,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
