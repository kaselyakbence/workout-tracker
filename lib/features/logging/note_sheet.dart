import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/notes_field.dart';

/// The session's note editor (LOG-1 (sprint 5), PROPOSED; not wireframed):
/// a small sheet with a multi-line field, Cancel and Save. Resolves to the
/// text on Save (the repository trims it, and empty text clears the note),
/// or `null` when cancelled or dismissed.
Future<String?> showNoteSheet(BuildContext context, {String? note}) =>
    showAppBottomSheet<String>(
      context: context,
      title: note == null ? Strings.addNote : Strings.editNote,
      builder: (_) => _NoteBody(note: note ?? ''),
    );

class _NoteBody extends StatefulWidget {
  const _NoteBody({required this.note});

  final String note;

  @override
  State<_NoteBody> createState() => _NoteBodyState();
}

class _NoteBodyState extends State<_NoteBody> {
  late final _text = TextEditingController(text: widget.note);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NotesField(
          controller: _text,
          sunken: true,
          autofocus: true,
          minLines: 3,
        ),
        const SizedBox(height: AppSpace.xxl),
        Row(
          children: [
            Expanded(
              child: AppButton.secondary(
                label: Strings.cancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: AppButton.primary(
                label: Strings.save,
                onPressed: () => Navigator.of(context).pop(_text.text),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
