import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/services/link_opener.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/app_info.dart';
import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../core/units.dart';
import '../../data/providers.dart';
import '../../domain/ads.dart';
import '../../domain/draft_policy.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/settings/appearance.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_switch.dart';
import '../../shared/widgets/inline_stepper.dart';
import '../../shared/widgets/section_label.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../../shared/widgets/theme_choice.dart';
import '../tools/import_export/show_import_export.dart';
import 'reminders_card.dart';
import 'support_flow.dart';
import 'theme_icon_flow.dart';

/// Whether Settings shows the HELP card with Replay tutorial (FIX-47,
/// amends RUN-8): debug builds only, so the first run can be retested.
/// Tests override it (`pumpApp(replayTutorial: true)`).
final replayTutorialEnabledProvider = Provider<bool>((ref) => kDebugMode);

/// Settings (wireframe 13, PRODUCT_SPEC section 13). Every control writes
/// through the settings repository and applies immediately.
/// The "Distance and speed" row (CARDIO-14): visible again since cardio
/// is built (sprint 3, T8).
const showDistanceSetting = true;

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);
    final t = context.tokens;
    final text = context.text;
    final support = ref.watch(supportRowProvider);

    Widget divider() => Divider(color: t.border, height: 1);

    // Outside the swipe loop since sprint 4: opened from the menu, closed
    // with the back arrow (NAV-19, NAV-26; Q35).
    // Leaving Settings confirms the theme and switches the icon (ICON-5).
    return ThemeIconGuard(
      child: AppScaffold(
        title: Strings.navSettings,
        leading: AppBarLeading.back,
        onLeadingPressed: () => ThemeIconGuard.close(context),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.xxs,
            AppSpace.screen,
            AppSpace.xxl,
          ),
          children: [
            // At the very top, above SUPPORT (Q65 a). Sprint 7 (THEME-13,
            // FIX-55, boards 100, 101): one compact card, Theme then Mode.
            const SectionLabel(Strings.settingsAppearance, top: 6),
            _AppearanceCard(
              theme: s.themeId,
              mode: s.mode,
              onTheme: repo.setThemeId,
              onMode: repo.setMode,
            ),
            // Sprint 5 (wireframe 81, SUP-1): below Appearance while ads are
            // allowed.
            if (support != SupportRow.hidden) ...[
              const SectionLabel(Strings.settingsSupport),
              AppCard(
                radius: AppRadius.settingsCard,
                padding: EdgeInsets.zero,
                child: _LinkRow(
                  label: Strings.supportDeveloper,
                  hint: support == SupportRow.capped
                      ? Strings.supportCapped(SupportRules.dailyCap)
                      : Strings.supportHint,
                  onTap: support == SupportRow.capped
                      ? null
                      : () =>
                            ref.read(supportFlowProvider.notifier).run(context),
                ),
              ),
            ],
            const SectionLabel(Strings.settingsUnits),
            _ControlCard(
              title: Strings.settingsWeight,
              hint: Strings.settingsWeightHint,
              // Wireframe 13: the distance unit for cardio (CARDIO-14).
              more: [
                if (showDistanceSetting)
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
                    trailing: InlineStepper(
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
                    trailing: InlineStepper(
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
            // REM-2 (PROPOSED position, A90): after the units and training
            // settings.
            const SectionLabel(Strings.settingsReminders),
            const RemindersCard(),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                    ),
                    child: divider(),
                  ),
                  // Sprint 3 (wireframe 13, CAT-5): between Import / Export
                  // and Hidden items, as drawn.
                  _LinkRow(
                    label: Strings.titleCategories,
                    onTap: () => context.push(Routes.settingsCategories),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                    ),
                    child: divider(),
                  ),
                  _LinkRow(
                    label: Strings.titleHiddenItems,
                    onTap: () => context.push(Routes.settingsHidden),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                    ),
                    child: divider(),
                  ),
                  // Sprint 4 (wireframe 13, PRE-11): last in the card, as
                  // drawn (CLN-4, Q29 open).
                  _LinkRow(
                    label: Strings.loadPresets,
                    onTap: () => context.push(Routes.loadPresets),
                  ),
                ],
              ),
            ),
            // Sprint 4 (wireframe 13, RUN-8); debug builds only since sprint 6
            // (FIX-47): the label and the card go together.
            if (ref.watch(replayTutorialEnabledProvider)) ...[
              const SectionLabel(Strings.settingsHelp),
              AppCard(
                radius: AppRadius.settingsCard,
                padding: EdgeInsets.zero,
                child: _LinkRow(
                  label: Strings.replayTutorial,
                  hint: Strings.replayTutorialNote,
                  onTap: () async {
                    await ref
                        .read(installStateRepositoryProvider)
                        .resetTutorial();
                    if (context.mounted) await context.push(Routes.firstRun);
                  },
                ),
              ),
            ],
            // Sprint 5 (wireframe 84, PRIV-1 to PRIV-3): after Help.
            const SectionLabel(Strings.settingsAbout),
            AppCard(
              radius: AppRadius.settingsCard,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _LinkRow(
                    label: Strings.privacyPolicy,
                    hint: Strings.opensInBrowser,
                    onTap: () => _openPrivacyPolicy(context, ref),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                    ),
                    child: divider(),
                  ),
                  _InfoRow(
                    label: Strings.appName,
                    hint: Strings.versionLine(AppInfo.version, AppInfo.build),
                  ),
                  if (ref.watch(legalNoticeEnabledProvider)) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.lg,
                      ),
                      child: divider(),
                    ),
                    _LinkRow(
                      label: Strings.legalNotice,
                      onTap: () => context.push(Routes.settingsLegal),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _openPrivacyPolicy(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final opened = await ref
        .read(linkOpenerProvider)
        .open(Uri.parse(AppInfo.privacyPolicyUrl));
    if (!opened && context.mounted) showAppSnack(context, Strings.linkFailed);
  }

  /// A stepper callback for [next], or `null` (disabled) at a limit.
  static VoidCallback? _onStep(int? next, Future<void> Function(int) save) =>
      next == null ? null : () => save(next);
}

/// Settings > Appearance (THEME-13, boards 100, 101): one card, padding
/// 14. The Theme row (title, the selected theme's name at the right) with
/// the tiles 10 below; a `divider` with 14 above and 12 below; the Mode row
/// ("Follows your phone" at the right with System) with the Light, Dark,
/// System switch 10 below. No mood lines.
class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({
    required this.theme,
    required this.mode,
    required this.onTheme,
    required this.onMode,
  });

  final ThemeId theme;
  final ModeSetting mode;
  final ValueChanged<ThemeId> onTheme;
  final ValueChanged<ModeSetting> onMode;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final t = context.tokens;
    Widget row(String title, Widget? trailing) => Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: Text(title, style: text.rowTitle)),
        ?trailing,
      ],
    );
    return AppCard(
      radius: AppRadius.settingsCard,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row(
            Strings.settingsTheme,
            Text(Strings.themeName(theme), style: text.secondary),
          ),
          const SizedBox(height: AppSpace.sm),
          Semantics(
            container: true,
            label: Strings.settingsTheme,
            child: ThemeTileRow(selected: theme, onChanged: onTheme),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: AppSpace.md),
            child: Divider(color: t.divider, height: 1),
          ),
          row(
            Strings.settingsMode,
            mode == ModeSetting.system
                ? Text(Strings.modeFollowsPhone, style: text.hint)
                : null,
          ),
          const SizedBox(height: AppSpace.sm),
          SegmentedTabs<ModeSetting>(
            segments: const [
              (value: ModeSetting.light, label: Strings.modeLight),
              (value: ModeSetting.dark, label: Strings.modeDark),
              (value: ModeSetting.system, label: Strings.modeSystem),
            ],
            selected: mode,
            onChanged: onMode,
          ),
        ],
      ),
    );
  }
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
              child: Divider(color: t.border, height: 1),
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

/// A 60-high row of plain text, title over a 13 dp `muted` note (the
/// version row of the ABOUT card).
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.hint});

  final String label;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: context.text.rowTitle),
                const SizedBox(height: 2),
                Text(hint, style: context.text.secondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A 60-high tappable row with a chevron (DATA, HELP and ABOUT cards), with an
/// optional 13 dp `muted` note 2 below the label (Replay tutorial).
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap, this.hint});

  final String label;
  final String? hint;

  /// `null` disables the row (the Support row at its cap, SUP-4): muted
  /// title and chevron, no tap.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onTap != null;
    final title = enabled
        ? context.text.rowTitle
        : context.text.rowTitle.copyWith(color: t.muted);
    return Semantics(
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            child: Row(
              children: [
                Expanded(
                  child: hint == null
                      ? Text(label, style: title)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label, style: title),
                            const SizedBox(height: 2),
                            Text(hint!, style: context.text.secondary),
                          ],
                        ),
                ),
                AppIcon(
                  AppIcons.chevronRight,
                  size: 20,
                  color: enabled ? t.text : t.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
