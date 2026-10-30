import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/strings.dart';
import '../data/providers.dart';
import '../domain/settings/theme_preference.dart';
import 'ads/banner_slot.dart';
import 'router.dart';
import 'services/draft_expiry.dart';
import 'services/timer_alerts_watcher.dart';
import 'theme/app_theme.dart';

final _darkTheme = buildAppTheme(Brightness.dark);
final _lightTheme = buildAppTheme(Brightness.light);

/// Root widget: wires the router and the theme preference into MaterialApp.
class WorkoutLogApp extends ConsumerWidget {
  const WorkoutLogApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(
      currentSettingsProvider.select((s) => s.theme),
    );
    return DraftExpiryWatcher(
      child: TimerAlertsWatcher(
        child: MaterialApp.router(
          title: Strings.appName,
          debugShowCheckedModeBanner: false,
          theme: _lightTheme,
          darkTheme: _darkTheme,
          themeMode: switch (preference) {
            ThemePreference.dark => ThemeMode.dark,
            ThemePreference.light => ThemeMode.light,
            ThemePreference.system => ThemeMode.system,
          },
          routerConfig: ref.watch(routerProvider),
          // The banner slot sits below the navigator (ADS-6, ADS-10).
          builder: (context, child) =>
              BannerSlotHost(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }
}
