import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// A compact numeric field for a set (wireframe 25): 46 high, radius 12,
/// `lineStrong` outline on `surface`, centred mono 17. [hasError] turns the
/// outline red; the message is shown by the caller.
class SetNumberField extends StatelessWidget {
  const SetNumberField({
    super.key,
    required this.controller,
    required this.semanticLabel,
    required this.decimal,
    this.hasError = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String semanticLabel;

  /// Weight (decimal keyboard) rather than reps (whole numbers).
  final bool decimal;
  final bool hasError;
  final ValueChanged<String>? onChanged;

  static const height = 46.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = context.text.monoInput;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.iconButton),
      borderSide: BorderSide(color: c, width: w),
    );
    // Centre the text line vertically in the 46 dp box.
    final vertical = (height - style.fontSize! * style.height!) / 2;
    return Semantics(
      label: semanticLabel,
      textField: true,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textAlign: TextAlign.center,
        style: style,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            decimal ? RegExp(r'[0-9.,]') : RegExp('[0-9]'),
          ),
        ],
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppSpace.xxs,
            vertical: vertical,
          ),
          border: border(hasError ? t.dangerText : t.lineStrong),
          enabledBorder: border(hasError ? t.dangerText : t.lineStrong),
          focusedBorder: border(hasError ? t.dangerText : t.accentText, 1.5),
        ),
      ),
    );
  }
}
