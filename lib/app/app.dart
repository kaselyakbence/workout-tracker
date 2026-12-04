import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/motion.dart';
import '../core/strings.dart';
import '../data/providers.dart';
import '../domain/settings/appearance.dart';
import '../features/hold/hold_watcher.dart';
import 'ads/banner_slot.dart';
import 'finish_celebration.dart';
import 'motion.dart';
import 'router.dart';
import 'services/draft_expiry.dart';
import 'services/streak_reminders.dart';
import 'services/timer_alerts_watcher.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

/// The two [ThemeData] of each theme, built once (THEME-1).
final _themes = {
  for (final id in ThemeId.values)
    id: (
      light: buildAppTheme(Brightness.light, theme: id),
      dark: buildAppTheme(Brightness.dark, theme: id),
    ),
};

/// Root widget: wires the router, the theme and the Mode into MaterialApp.
class WorkoutLogApp extends ConsumerWidget {
  const WorkoutLogApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (mode, themeId) = ref.watch(
      currentSettingsProvider.select((s) => (s.mode, s.themeId)),
    );
    final themes = _themes[themeId]!;
    final reduced = reducedMotion(context);
    return DraftExpiryWatcher(
      child: StreakReminderWatcher(
        child: TimerAlertsWatcher(
          // TIME-12, TIME-13 (sprint 8): the stopwatch's notifications.
          child: HoldWatcher(
            child: MaterialApp.router(
              title: Strings.appName,
              debugShowCheckedModeBanner: false,
              theme: themes.light,
              darkTheme: themes.dark,
              themeMode: switch (mode) {
                ModeSetting.dark => ThemeMode.dark,
                ModeSetting.light => ThemeMode.light,
                ModeSetting.system => ThemeMode.system,
              },
              // ANIM-5: a theme or mode change cross-fades the colours (the
              // tokens lerp), instantly with reduced motion.
              themeAnimationDuration: AppMotion.orNone(
                AppMotion.themeChange,
                reduced: reduced,
              ),
              themeAnimationCurve: AppMotion.loop.curve,
              routerConfig: ref.watch(routerProvider),
              // The banner slot sits below the navigator (ADS-6, ADS-10); the
              // finish celebrations above it (ANIM-1, ANIM-2).
              builder: (context, child) =>
                  AnnotatedRegion<SystemUiOverlayStyle>(
                    value: systemBarsStyle(context.tokens),
                    child: BannerSlotHost(
                      child: FinishCelebrationLayer(
                        child: child ?? const SizedBox.shrink(),
                      ),
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Status and navigation bar icons follow the mode (THEME-6); the
/// navigation bar takes `bg` (THEME-6 PROPOSED, A80).
SystemUiOverlayStyle systemBarsStyle(AppTokens t) {
  final icons = t.isDark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: icons,
    statusBarBrightness: t.isDark ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: t.bg,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: icons,
  );
}
