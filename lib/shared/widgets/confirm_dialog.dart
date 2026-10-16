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

/// A dialog with full-width buttons stacked (wireframe 34, Finish
/// workout): message, buttons with a gap of 10 (18 above), and an optional
/// muted text button (48 high, 6 above).
class StackedDialog extends StatelessWidget {
  const StackedDialog({
    super.key,
    required this.title,
    required this.message,
    required this.actions,
    this.textAction,
  });

  final String title;
  final String message;
  final List<Widget> actions;
  final ({String label, VoidCallback onPressed})? textAction;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final textAction = this.textAction;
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
            const SizedBox(height: AppSpace.xs),
            DialogMessage(message),
            for (var i = 0; i < actions.length; i++) ...[
              SizedBox(height: i == 0 ? 18 : AppSpace.sm),
              actions[i],
            ],
            if (textAction != null) ...[
              const SizedBox(height: 6),
              SizedBox(
                height: 48,
                child: TextButton(
                  onPressed: textAction.onPressed,
                  style: TextButton.styleFrom(
                    foregroundColor: t.muted,
                    textStyle: context.text.buttonCompact,
                  ),
                  child: Text(
                    textAction.label,
                    style: context.text.buttonCompact.copyWith(color: t.muted),
                  ),
                ),
              ),
            ],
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
