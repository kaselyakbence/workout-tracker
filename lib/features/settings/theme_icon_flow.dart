import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_scaffold.dart';
import '../../app/services/app_icon_switcher.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/app_icon.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/confirm_dialog.dart';

/// Brings the launcher icon in line with the confirmed theme (ICON-5).
/// The theme is already stored (it is written on the tap), so a launcher
/// that closes the app on the switch loses nothing. [notice] runs before
/// the first switch from Settings (ICON-6); without it (the first run,
/// RUN-12) the icon switches silently. It reads through [container], so
/// it may outlive the screen that started it.
Future<void> confirmThemeIcon(
  ProviderContainer container, {
  Future<void> Function()? notice,
}) async {
  final switcher = container.read(appIconSwitcherProvider);
  final install = container.read(installStateRepositoryProvider);
  final theme = container.read(currentSettingsProvider).themeId;
  final change = AppIconRules.onConfirm(
    theme: theme,
    enabled: await switcher.enabled(),
    inSettings: notice != null,
    noticeSeen: notice != null && await install.iconNoticeSeen(),
  );
  switch (change) {
    case IconChange.none:
      return;
    case IconChange.noticeThenSwitch:
      await notice!();
      await install.setIconNoticeSeen();
    case IconChange.switchIcon:
  }
  await switcher.select(theme);
}

/// ICON-6 (PROPOSED copy, not wireframed): the app dialog with one OK.
Future<void> showIconNotice(BuildContext context) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (context) => AppDialog(
    title: Strings.iconNoticeTitle,
    body: const Padding(
      padding: EdgeInsets.only(top: AppSpace.xs),
      child: DialogMessage(Strings.iconNoticeBody),
    ),
    actions: [
      AppButton.primary(
        label: Strings.ok,
        compact: true,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  ),
);

/// Leaving Settings confirms the theme (ICON-5, Q65 b): every way out
/// (the back arrow, the edge swipe and system Back) comes here first; the
/// notice shows over Settings the first time, then Settings closes and the
/// icon switches.
class ThemeIconGuard extends StatefulWidget {
  const ThemeIconGuard({super.key, required this.child});

  final Widget child;

  /// The leading button's (and so the edge swipe's) action: a pop the
  /// guard sees.
  static void close(BuildContext context) => Navigator.of(context).maybePop();

  @override
  State<ThemeIconGuard> createState() => _ThemeIconGuardState();
}

class _ThemeIconGuardState extends State<ThemeIconGuard> {
  /// Set while leaving: a second Back doesn't run it twice.
  bool _leaving = false;

  Future<void> _onPop(bool didPop) async {
    if (didPop || _leaving) return;
    _leaving = true;
    await confirmThemeIcon(
      ProviderScope.containerOf(context, listen: false),
      notice: () => showIconNotice(context),
    );
    // Home when Settings was opened on its own (a deep link).
    if (mounted) AppScaffold.popOrHome(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) => _onPop(didPop),
    child: widget.child,
  );
}
