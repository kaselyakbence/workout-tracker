import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// A compact numeric field for a set (wireframe 25): 46 high, radius 12,
/// `border2` outline on `surface`, centred mono 17. [hasError] turns the
/// outline red; the message is shown by the caller.
class SetNumberField extends StatelessWidget {
  const SetNumberField({
    super.key,
    required this.controller,
    required this.semanticLabel,
    required this.decimal,
    this.hasError = false,
    this.warned = false,
    this.onChanged,
    this.onTap,
  });

  final TextEditingController controller;
  final String semanticLabel;

  /// Weight (decimal keyboard) rather than reps (whole numbers).
  final bool decimal;
  final bool hasError;

  /// An unusual value (WARN-2, board 119): a 2 dp `warning` outline and
  /// `warning` text. An error outline wins.
  final bool warned;
  final ValueChanged<String>? onChanged;

  /// Makes the field read-only: a tap calls this instead of typing (a time
  /// set's hold, set through the typed-time pop-up, TIME-4 (sprint 8)).
  final VoidCallback? onTap;

  static const height = 46.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final warn = warned && !hasError;
    final style = context.text.monoInput.copyWith(
      color: warn ? t.warning : null,
    );
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.iconButton),
      borderSide: BorderSide(color: c, width: w),
    );
    // Centre the text line vertically in the 46 dp box.
    final vertical = (height - style.fontSize! * style.height!) / 2;
    final onTap = this.onTap;
    return Semantics(
      label: semanticLabel,
      textField: onTap == null,
      button: onTap != null,
      onTap: onTap,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        readOnly: onTap != null,
        onTap: onTap,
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
          border: warn
              ? border(t.warning, AppSize.warnedField)
              : border(hasError ? t.dangerText : t.border2),
          enabledBorder: warn
              ? border(t.warning, AppSize.warnedField)
              : border(hasError ? t.dangerText : t.border2),
          focusedBorder: warn
              ? border(t.warning, AppSize.warnedField)
              : border(hasError ? t.dangerText : t.primaryText, 1.5),
        ),
      ),
    );
  }
}
