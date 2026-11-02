import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_square_button.dart';

/// The note button at the end of the Log's THIS SESSION row (wireframe 7,
/// LOG-1 (sprint 5)): 44 dp, a 20 dp speech-bubble icon (stroke 2), and a
/// small accent dot when the session has a note (not wireframed: 8 dp,
/// `primaryText`, at the icon's top right, like the date button's dot).
class NoteButton extends StatelessWidget {
  const NoteButton({super.key, required this.hasNote, required this.onPressed});

  final bool hasNote;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IconSquareButton(
          icon: AppIcons.note,
          iconSize: 20,
          semanticLabel: hasNote ? Strings.editNote : Strings.addNote,
          onPressed: onPressed,
        ),
        if (hasNote)
          Positioned(
            right: 9,
            top: 9,
            child: IgnorePointer(
              child: Container(
                key: const ValueKey('noteDot'),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  // `primaryText`: a state marker (D26).
                  color: context.tokens.primaryText,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
