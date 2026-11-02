import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';

/// The 48 dp notes field (wireframes 12, 29): `surface`, `border` outline,
/// radius 14, 15 px text, "Add a note (optional)". Also the Log's note
/// sheet (LOG-1 (sprint 5)): [sunken] on the sheet, [minLines] taller.
class NotesField extends StatelessWidget {
  const NotesField({
    super.key,
    required this.controller,
    this.onChanged,
    this.sunken = false,
    this.autofocus = false,
    this.minLines,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  /// `bg` fill, for a field on a sheet (like `AppTextField.sunken`).
  final bool sunken;
  final bool autofocus;
  final int? minLines;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: t.border),
    );
    return Semantics(
      label: Strings.notes,
      textField: true,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        autofocus: autofocus,
        minLines: minLines,
        maxLines: null,
        textCapitalization: TextCapitalization.sentences,
        style: context.text.body,
        decoration: InputDecoration(
          hintText: Strings.notesPlaceholder,
          hintStyle: context.text.body.copyWith(color: t.muted),
          fillColor: sunken ? t.bg : t.surface,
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
