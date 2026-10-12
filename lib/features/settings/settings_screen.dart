import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../core/units.dart';
import '../../data/providers.dart';
import '../../domain/draft_policy.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/settings/theme_preference.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/section_label.dart';
import '../../shared/widgets/segmented_tabs.dart';

/// Settings (wireframe 13, PRODUCT_SPEC section 13). Every control writes
/// through the settings repository and applies immediately.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final t = context.tokens;
    final text = context.text;

    Widget divider() => Divider(color: t.line, height: 1);

    return AppScaffold(
      title: Strings.navSettings,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xxs,
          AppSpace.screen,
          AppSpace.xxl,
        ),
        children: [
          const SectionLabel(Strings.settingsAppearance, top: 6),
          _ControlCard(
            title: Strings.settingsTheme,
            hint: s.theme == ThemePreference.system
                ? Strings.settingsThemeHintSystem
                : Strings.settingsThemeHintDefault,
            child: SegmentedTabs<ThemePreference>(
              segments: const [
                (value: ThemePreference.dark, label: Strings.themeDark),
                (value: ThemePreference.light, label: Strings.themeLight),
                (value: ThemePreference.system, label: Strings.themeSystem),
              ],
              selected: s.theme,
              onChanged: repo.setTheme,
            ),
          ),
          const SectionLabel(Strings.settingsUnits),
          _ControlCard(
            title: Strings.settingsWeight,
            hint: Strings.settingsWeightHint,
            child: SegmentedTabs<WeightUnit>(
              segments: const [
                (value: WeightUnit.lb, label: Strings.unitPounds),
                (value: WeightUnit.kg, label: Strings.unitKilograms),
              ],
              selected: s.weightUnit,
              onChanged: repo.setWeightUnit,
            ),
          ),
          const SectionLabel(Strings.settingsTraining),
          AppCard(
            radius: AppRadius.settingsCard,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.xxs,
            ),
            child: Column(
              children: [
                _SettingRow(
                  title: Strings.settingsRestTimer,
                  hint: Strings.settingsRestTimerHint,
                  trailing: _Stepper(
                    value: formatMinutesSeconds(s.restSeconds),
                    valueWidth: 64,
                    valueStyle: text.mono.copyWith(fontSize: 18),
                    decreaseLabel: Strings.settingsRestDecrease,
                    increaseLabel: Strings.settingsRestIncrease,
                    onDecrease: s.restSeconds > RestTimerLimits.minSeconds
                        ? () => repo.setRestSeconds(
                            s.restSeconds - RestTimerLimits.stepSeconds,
                          )
                        : null,
                    onIncrease: s.restSeconds < RestTimerLimits.maxSeconds
                        ? () => repo.setRestSeconds(
                            s.restSeconds + RestTimerLimits.stepSeconds,
                          )
                        : null,
                  ),
                ),
                divider(),
                _SettingRow(
                  title: Strings.settingsUnfinished,
                  hint: Strings.settingsUnfinishedHint,
                  trailing: _Stepper(
                    value: Strings.days(s.draftRetentionDays),
                    valueWidth: 72,
                    valueStyle: text.mono.copyWith(fontSize: 15),
                    decreaseLabel: Strings.settingsFewerDays,
                    increaseLabel: Strings.settingsMoreDays,
                    onDecrease:
                        s.draftRetentionDays > DraftPolicy.minRetentionDays
                        ? () => repo.setDraftRetentionDays(
                            s.draftRetentionDays - 1,
                          )
                        : null,
                    onIncrease:
                        s.draftRetentionDays < DraftPolicy.maxRetentionDays
                        ? () => repo.setDraftRetentionDays(
                            s.draftRetentionDays + 1,
                          )
                        : null,
                  ),
                ),
                divider(),
                _SettingRow(
                  title: Strings.settingsWeekStart,
                  hint: Strings.settingsWeekStartHint,
                  trailing: SegmentedTabs<WeekStart>(
                    segments: const [
                      (value: WeekStart.mon, label: Strings.weekMon),
                      (value: WeekStart.sun, label: Strings.weekSun),
                    ],
                    selected: s.weekStart,
                    onChanged: repo.setWeekStart,
                    segmentWidth: 64,
                    segmentHeight: 40,
                  ),
                ),
              ],
            ),
          ),
          const SectionLabel(Strings.settingsData),
          AppCard(
            radius: AppRadius.settingsCard,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _LinkRow(
                  label: Strings.importExport,
                  onTap: () => _showImportExportPending(context),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                  child: divider(),
                ),
                _LinkRow(
                  label: Strings.titleHiddenItems,
                  onTap: () => context.push(Routes.settingsHidden),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Phase 7 replaces this with the Import / Export modal (SET-6).
  void _showImportExportPending(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AppDialog(
        title: Strings.importExport,
        body: Padding(
          padding: const EdgeInsets.only(top: AppSpace.xs),
          child: Text(
            Strings.importExportPending,
            style: context.text.body.copyWith(
              fontSize: 14,
              height: 1.5,
              color: context.tokens.muted,
            ),
          ),
        ),
        actions: [
          AppButton.secondary(
            label: Strings.ok,
            compact: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// A settings card with a title, a muted hint and a control below.
class _ControlCard extends StatelessWidget {
  const _ControlCard({
    required this.title,
    required this.hint,
    required this.child,
  });

  final String title;
  final String hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return AppCard(
      radius: AppRadius.settingsCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: text.rowTitle),
          const SizedBox(height: 2),
          Text(hint, style: text.secondary),
          const SizedBox(height: AppSpace.md),
          child,
        ],
      ),
    );
  }
}

/// A 64-high row: title and hint on the left, a control on the right.
class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.hint,
    required this.trailing,
  });

  final String title;
  final String hint;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.rowTitle),
                  const SizedBox(height: 2),
                  Text(hint, style: text.secondary),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.xs),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// Minus / value / plus with 44×44 outlined buttons (gap 4).
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.valueWidth,
    required this.valueStyle,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String value;
  final double valueWidth;
  final TextStyle valueStyle;
  final String decreaseLabel;
  final String increaseLabel;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconSquareButton(
          icon: AppIcons.minus,
          iconSize: AppSize.iconSmall,
          semanticLabel: decreaseLabel,
          onPressed: onDecrease,
          style: IconSquareStyle.outlined,
        ),
        const SizedBox(width: AppSpace.xxs),
        // At least the wireframe width; grows with large text instead of
        // wrapping "01:45".
        ConstrainedBox(
          constraints: BoxConstraints(minWidth: valueWidth),
          child: Semantics(
            liveRegion: true,
            child: Text(
              value,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              style: valueStyle,
            ),
          ),
        ),
        const SizedBox(width: AppSpace.xxs),
        IconSquareButton(
          icon: AppIcons.plus,
          iconSize: AppSize.iconSmall,
          semanticLabel: increaseLabel,
          onPressed: onIncrease,
          style: IconSquareStyle.outlined,
        ),
      ],
    );
  }
}

/// A 60-high tappable row with a chevron (DATA card).
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            child: Row(
              children: [
                Expanded(child: Text(label, style: context.text.rowTitle)),
                AppIcon(
                  AppIcons.chevronRight,
                  size: 20,
                  color: context.tokens.text,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
