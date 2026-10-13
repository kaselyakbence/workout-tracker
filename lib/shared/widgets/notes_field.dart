import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';

/// The 48 dp notes field (wireframes 7, 12): `surface`, `line` outline,
/// radius 14, 15 px text, "Add a note (optional)".
class NotesField extends StatelessWidget {
  const NotesField({super.key, required this.controller, this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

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
