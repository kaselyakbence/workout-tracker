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
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_switch.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/section_label.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../tools/import_export/show_import_export.dart';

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
            // Sprint 2 (wireframe 13): the distance unit for cardio
            // (CARD-4). Saved now; used from phase S7.
            more: [
              (
                title: Strings.settingsDistance,
                hint: Strings.settingsDistanceHint,
                child: SegmentedTabs<DistanceUnit>(
                  segments: const [
                    (value: DistanceUnit.km, label: Strings.unitKm),
                    (value: DistanceUnit.mi, label: Strings.unitMi),
                  ],
                  selected: s.distanceUnit,
                  onChanged: repo.setDistanceUnit,
                ),
              ),
            ],
            child: SegmentedTabs<WeightUnit>(
              segments: const [
                (value: WeightUnit.kg, label: Strings.unitKilograms),
                (value: WeightUnit.lb, label: Strings.unitPounds),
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
                    valueStyle: text.monoValue,
                    decreaseLabel: Strings.settingsRestDecrease,
                    increaseLabel: Strings.settingsRestIncrease,
                    onDecrease: _onStep(
                      RestTimerLimits.step(s.restSeconds, -1),
                      repo.setRestSeconds,
                    ),
                    onIncrease: _onStep(
                      RestTimerLimits.step(s.restSeconds, 1),
                      repo.setRestSeconds,
                    ),
                  ),
                ),
                divider(),
                _SettingRow(
                  title: Strings.settingsAutoStart,
                  hint: Strings.settingsAutoStartHint,
                  gap: AppSpace.md,
                  trailing: AppSwitch(
                    value: s.autoStartRestTimer,
                    onChanged: repo.setAutoStartRestTimer,
                    semanticLabel: Strings.settingsAutoStart,
                  ),
                ),
                divider(),
                _SettingRow(
                  title: Strings.settingsUnfinished,
                  hint: Strings.settingsUnfinishedHint,
                  trailing: _Stepper(
                    value: Strings.days(s.draftRetentionDays),
                    valueWidth: 72,
                    valueStyle: text.monoSet,
                    decreaseLabel: Strings.settingsFewerDays,
                    increaseLabel: Strings.settingsMoreDays,
                    onDecrease: _onStep(
                      DraftPolicy.stepRetentionDays(s.draftRetentionDays, -1),
                      repo.setDraftRetentionDays,
                    ),
                    onIncrease: _onStep(
                      DraftPolicy.stepRetentionDays(s.draftRetentionDays, 1),
                      repo.setDraftRetentionDays,
                    ),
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
                  onTap: () => showImportExport(context),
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

  /// A stepper callback for [next], or `null` (disabled) at a limit.
  static VoidCallback? _onStep(int? next, Future<void> Function(int) save) =>
      next == null ? null : () => save(next);
}

/// A settings card with a title, a muted hint and a control below; [more]
/// adds further sections, each after a 1 px divider with 16 above and
/// below (the Units card, wireframe 13).
class _ControlCard extends StatelessWidget {
  const _ControlCard({
    required this.title,
    required this.hint,
    required this.child,
    this.more = const [],
  });

  final String title;
  final String hint;
  final Widget child;
  final List<({String title, String hint, Widget child})> more;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final t = context.tokens;
    List<Widget> section(String title, String hint, Widget child) => [
      Text(title, style: text.rowTitle),
      const SizedBox(height: 2),
      Text(hint, style: text.secondary),
      const SizedBox(height: AppSpace.md),
      child,
    ];
    return AppCard(
      radius: AppRadius.settingsCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...section(title, hint, child),
          for (final m in more) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
              child: Divider(color: t.line, height: 1),
            ),
            ...section(m.title, m.hint, m.child),
          ],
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
    this.gap = AppSpace.xs,
  });

  final String title;
  final String hint;
  final Widget trailing;

  /// Space between the texts and the control (the switch row: 12).
  final double gap;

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
            SizedBox(width: gap),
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
