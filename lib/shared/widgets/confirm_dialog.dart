import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_button.dart';

/// The wireframe dialog frame: inset 20, padding 20, `surface`, radius 24,
/// title 20/w700, then [body] and a row of buttons (gap 10, 18 above).
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.body,
    required this.actions,
  });

  final String title;
  final Widget body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xl + AppSize.border),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: context.text.dialogTitle),
            ),
            body,
            const SizedBox(height: 18),
            Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpace.sm),
                  Expanded(child: actions[i]),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Muted dialog body text (14, line-height 1.5).
class DialogMessage extends StatelessWidget {
  const DialogMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) =>
      Text(message, style: context.text.paragraph);
}

/// Asks the user to confirm; resolves to `true` only on [confirmLabel].
Future<bool> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String cancelLabel,
  required String confirmLabel,
  AppButtonKind confirmKind = AppButtonKind.primary,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AppDialog(
      title: title,
      body: Padding(
        padding: const EdgeInsets.only(top: AppSpace.xs),
        child: DialogMessage(message),
      ),
      actions: [
        AppButton.secondary(
          label: cancelLabel,
          compact: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AppButton(
          kind: confirmKind,
          label: confirmLabel,
          compact: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    ),
  );
  return result ?? false;
}
