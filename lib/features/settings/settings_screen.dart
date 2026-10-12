import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_scaffold.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/settings/theme_preference.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/section_label.dart';
import '../../shared/widgets/segmented_tabs.dart';

/// Settings (wireframe 13).
///
/// Phase 1: only the theme control exists (persisted). Phase 2 adds the
/// remaining sections.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(currentSettingsProvider.select((s) => s.theme));
    final text = context.text;
    return AppScaffold(
      title: Strings.navSettings,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xs,
          AppSpace.screen,
          AppSpace.xxl,
        ),
        children: [
          const SectionLabel(Strings.settingsAppearance),
          const SizedBox(height: AppSpace.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Strings.settingsTheme, style: text.bodyStrong),
                const SizedBox(height: 2),
                Text(Strings.settingsThemeHint, style: text.secondary),
                const SizedBox(height: AppSpace.md),
                SegmentedTabs<ThemePreference>(
                  segments: const [
                    (value: ThemePreference.dark, label: Strings.themeDark),
                    (value: ThemePreference.light, label: Strings.themeLight),
                    (value: ThemePreference.system, label: Strings.themeSystem),
                  ],
                  selected: theme,
                  onChanged: ref.read(settingsRepositoryProvider).setTheme,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
