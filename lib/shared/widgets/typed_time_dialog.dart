import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/typed_time.dart';
import 'app_button.dart';

/// The typed-time pop-up (POP-1 to POP-5; boards 137, 151 to 154): a
/// title, one line of explanation, **min** and **sec** number fields, then
/// Cancel (outlined) and Save (filled), each half the width, 54 dp tall,
/// radius 16. One shared component: the rest timer number and Edit
/// exercise's Rest time (POP-4), the cardio Duration card (POP-5) and,
/// from Y4, the Time card's goal (POP-3).
///
/// Resolves to the typed time in seconds (POP-2: an empty field counts as
/// 0, seconds above 59 carry, stopped at [TypedTimeKind.maxSeconds]), or
/// `null` when closed by Cancel, a tap outside or Back.
Future<int?> showTypedTimeDialog({
  required BuildContext context,
  required String title,
  required String note,
  required int initialSeconds,
  required TypedTimeKind kind,
}) => showDialog<int>(
  context: context,
  builder: (_) => TypedTimeDialog(
    title: title,
    note: note,
    initialSeconds: initialSeconds,
    kind: kind,
  ),
);

class TypedTimeDialog extends StatefulWidget {
  const TypedTimeDialog({
    super.key,
    required this.title,
    required this.note,
    required this.initialSeconds,
    required this.kind,
  });

  final String title;
  final String note;
  final int initialSeconds;
  final TypedTimeKind kind;

  @override
  State<TypedTimeDialog> createState() => _TypedTimeDialogState();
}

class _TypedTimeDialogState extends State<TypedTimeDialog> {
  late final TextEditingController _minutes;
  late final TextEditingController _seconds;
  final _minutesFocus = FocusNode();
  final _secondsFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final f = TypedTime.fields(
      widget.initialSeconds.clamp(0, widget.kind.maxSeconds),
    );
    _minutes = TextEditingController(text: f.minutes);
    _seconds = TextEditingController(text: f.seconds);
    // Typing replaces the field's value: select it all on focus.
    for (final (node, c) in [
      (_minutesFocus, _minutes),
      (_secondsFocus, _seconds),
    ]) {
      node.addListener(() {
        if (node.hasFocus) {
          c.selection = TextSelection(
            baseOffset: 0,
            extentOffset: c.text.length,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _minutes.dispose();
    _seconds.dispose();
    _minutesFocus.dispose();
    _secondsFocus.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(
    context,
  ).pop(TypedTime.seconds(_minutes.text, _seconds.text, widget.kind));

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Dialog(
      // Board 137: 24 from the screen sides, `border2` outline, radius 24.
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpace.xxl),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
        side: BorderSide(color: t.border2),
      ),
      child: Padding(
        // 22 20 12 20 inside the 1 dp border (border-box in the board).
        padding: const EdgeInsets.fromLTRB(
          AppSpace.xl + AppSize.border,
          22 + AppSize.border,
          AppSpace.xl + AppSize.border,
          AppSpace.md + AppSize.border,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(widget.title, style: text.tileTitle),
            ),
            const SizedBox(height: AppSpace.xxs),
            Text(widget.note, style: text.smallNote),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _TimeField(
                    controller: _minutes,
                    focusNode: _minutesFocus,
                    unit: Strings.typedTimeMinutes,
                    semanticLabel: Strings.typedTimeField(
                      widget.title,
                      Strings.typedTimeMinutes,
                    ),
                    digits: widget.kind.minuteDigits,
                    autofocus: true,
                    action: TextInputAction.next,
                    onSubmitted: (_) => _secondsFocus.requestFocus(),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                SizedBox(
                  height: _TimeField.height,
                  child: Center(
                    child: ExcludeSemantics(
                      child: Text(':', style: text.timeColon),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: _TimeField(
                    controller: _seconds,
                    focusNode: _secondsFocus,
                    unit: Strings.typedTimeSeconds,
                    semanticLabel: Strings.typedTimeField(
                      widget.title,
                      Strings.typedTimeSeconds,
                    ),
                    digits: TypedTime.secondDigits,
                    action: TextInputAction.done,
                    onSubmitted: (_) => _save(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: AppButton.secondary(
                    label: Strings.cancel,
                    strong: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: AppButton.primary(
                    label: Strings.save,
                    onPressed: _save,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}

/// One number field of the pop-up (board 137): 56 tall, radius 14, `bg`
/// fill, a 2 dp outline in the theme's mark colour (THEME-15), mono 28
/// centred, its unit (12, muted) 6 below.
class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.controller,
    required this.focusNode,
    required this.unit,
    required this.semanticLabel,
    required this.digits,
    required this.action,
    required this.onSubmitted,
    this.autofocus = false,
  });

  static const height = 56.0;
  static const _outline = 2.0;

  final TextEditingController controller;
  final FocusNode focusNode;
  final String unit;
  final String semanticLabel;
  final int digits;
  final TextInputAction action;
  final ValueChanged<String> onSubmitted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: t.mark, width: _outline),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: Semantics(
            label: semanticLabel,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: autofocus,
              textAlign: TextAlign.center,
              textAlignVertical: TextAlignVertical.center,
              expands: true,
              maxLines: null,
              style: text.timeField,
              cursorColor: t.mark,
              keyboardType: TextInputType.number,
              textInputAction: action,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(digits),
              ],
              onSubmitted: onSubmitted,
              decoration: InputDecoration(
                filled: true,
                fillColor: t.bg,
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
                border: border,
                enabledBorder: border,
                focusedBorder: border,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: Text(unit, textAlign: TextAlign.center, style: text.hint),
        ),
      ],
    );
  }
}
