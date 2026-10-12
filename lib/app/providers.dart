import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock.dart';
import '../domain/settings/theme_preference.dart';

/// The app-wide [Clock]. Tests override it with a fixed clock.
final clockProvider = Provider<Clock>((ref) => const SystemClock());

/// Current theme choice.
///
/// Phase 0: held in memory only (a temporary toggle). Phase 2 backs it with
/// the persisted settings store.
final themePreferenceProvider =
    NotifierProvider<ThemePreferenceNotifier, ThemePreference>(
      ThemePreferenceNotifier.new,
    );

class ThemePreferenceNotifier extends Notifier<ThemePreference> {
  @override
  ThemePreference build() => ThemePreference.defaultValue;

  void select(ThemePreference value) => state = value;
}
