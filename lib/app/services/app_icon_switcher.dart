import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_icon.dart';
import '../../domain/settings/appearance.dart';

/// The launcher icon per theme (ICON-1, ICON-4): one enabled alias of the
/// launcher entry. No permission is needed.
abstract interface class AppIconSwitcher {
  /// The theme whose icon is enabled now; `null` where there are no icons
  /// to switch (not Android, or the alias can't be read).
  Future<ThemeId?> enabled();

  /// Enables [theme]'s alias and disables the others, without killing the
  /// app (some launchers still close it: save state first, ICON-5).
  Future<void> select(ThemeId theme);
}

/// Android: `MainActivity`'s `workouttracker/app_icon` channel.
class PlatformAppIconSwitcher implements AppIconSwitcher {
  const PlatformAppIconSwitcher();

  static const _channel = MethodChannel('workouttracker/app_icon');

  @override
  Future<ThemeId?> enabled() async {
    if (!Platform.isAndroid) return null;
    try {
      return AppIconRules.themeOfAlias(
        await _channel.invokeMethod<String>('enabled'),
      );
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> select(ThemeId theme) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('select', AppIconRules.aliasFor(theme));
    } on PlatformException {
      // The icon stays as it was; the next confirmation tries again.
    }
  }
}

final appIconSwitcherProvider = Provider<AppIconSwitcher>(
  (ref) => const PlatformAppIconSwitcher(),
);
