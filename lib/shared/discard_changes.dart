import 'package:flutter/material.dart';

import '../core/strings.dart';
import 'widgets/app_button.dart';
import 'widgets/confirm_dialog.dart';

/// The Edit session dialog (HIST-5): "Discard changes?" with Keep editing
/// and Discard. Returns whether the user chose Discard.
Future<bool> confirmDiscardChanges(
  BuildContext context, {
  String message = Strings.discardChangesBody,
}) => showConfirmDialog(
  context: context,
  title: Strings.discardChangesTitle,
  message: message,
  cancelLabel: Strings.keepEditing,
  confirmLabel: Strings.discard,
  confirmKind: AppButtonKind.dangerConfirm,
);

/// Asks [confirmDiscardChanges] before an edit screen closes while
/// [hasChanges] is true (DISC-1, DISC-2); with no change it closes
/// silently. It catches every pop that asks first: system Back, and the X
/// and the edge swipe when the screen's leading action is [close].
/// Save, Hide and Delete pop or navigate directly and are not asked.
class DiscardChangesGuard extends StatefulWidget {
  const DiscardChangesGuard({
    super.key,
    required this.hasChanges,
    required this.message,
    required this.child,
    this.active = true,
    this.onClose,
  });

  /// False while the page only shows something: leaving it is plain Back.
  final bool active;

  /// What closing does instead of leaving the page: an editor inside a page
  /// (RATE-10) returns to it.
  final VoidCallback? onClose;

  /// Read when the screen is about to close, so the form needn't rebuild
  /// on every keystroke.
  final bool Function() hasChanges;
  final String message;
  final Widget child;

  /// The leading button's (and so the edge swipe's) action on a guarded
  /// screen: a pop the guard can stop.
  static void close(BuildContext context) => Navigator.of(context).maybePop();

  @override
  State<DiscardChangesGuard> createState() => _DiscardChangesGuardState();
}

class _DiscardChangesGuardState extends State<DiscardChangesGuard> {
  /// Set while the dialog is open: a second Back or swipe doesn't stack
  /// another one.
  bool _asking = false;

  Future<void> _onPop(bool didPop) async {
    if (didPop || _asking) return;
    final navigator = Navigator.of(context);
    if (widget.hasChanges()) {
      _asking = true;
      final discard = await confirmDiscardChanges(
        context,
        message: widget.message,
      );
      _asking = false;
      if (!discard || !mounted) return;
    }
    final onClose = widget.onClose;
    onClose == null ? navigator.pop() : onClose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !widget.active,
    onPopInvokedWithResult: (didPop, _) => _onPop(didPop),
    child: widget.child,
  );
}
