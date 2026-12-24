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
    this.roomy = false,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  /// `bg` fill, for a field on a sheet (like `AppTextField.sunken`).
  final bool sunken;
  final bool autofocus;
  final int? minLines;

  /// The rating page's box (board 170): 84 dp high, growing with the text,
  /// a `border2` outline and a line height of 1.5.
  final bool roomy;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: roomy ? t.border2 : t.border),
    );
    final style = roomy
        ? context.text.body.copyWith(height: 1.5)
        : context.text.body;
    // Its own node, so it never merges with a card's label. No `textField`
    // flag here: it would split the label from the field's own node.
    return Semantics(
      container: true,
      label: Strings.notes,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        autofocus: autofocus,
        minLines: minLines ?? (roomy ? 2 : null),
        maxLines: null,
        textCapitalization: TextCapitalization.sentences,
        // An outlined field centres its text; the board has it at the top.
        textAlignVertical: roomy ? TextAlignVertical.top : null,
        style: style,
        decoration: InputDecoration(
          hintText: Strings.notesPlaceholder,
          hintStyle: style.copyWith(color: t.muted),
          fillColor: sunken ? t.bg : t.surface,
          isDense: true,
          constraints: const BoxConstraints(minHeight: 48),
          // 14 + one 15 px line (Manrope's is 20, S9) + 14 = the drawn 48 dp
          // (boards 187, 188, 192); 13 in the note sheet's taller box.
          // 15 dp text inset minus the 4 dp Material adds (see app_theme).
          // Roomy: 13 + two lines of 22 (Manrope's, S9) + 27 = the drawn 84
          // dp, the text at the top. Not a minimum height: the outline is
          // drawn around the text, not around that.
          contentPadding: roomy
              ? const EdgeInsets.fromLTRB(11, 13, 11, 27)
              : EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: minLines == null ? 14 : 13,
                ),
          border: border,
          enabledBorder: border,
        ),
      ),
    );
  }
}
