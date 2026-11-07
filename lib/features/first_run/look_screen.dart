import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/settings/appearance.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/theme_choice.dart';
import 'first_run_flow.dart';
import 'first_run_progress.dart';

/// First run, step 2: Pick your look (87, 88, RUN-9 to RUN-11). Like
/// Units, each tap writes the setting Settings shows straight away, so the
/// whole screen recolours at once and Skip, Continue and Back keep what is
/// selected. A fresh install starts from Cobalt and System; a replay from
/// the current settings. Four cards since sprint 7 (THEME-14): the board
/// tightens the spacing so they fit (4 above the title, 8 gaps, 18 above
/// the labels, the button 24 from the bottom).
class LookScreen extends ConsumerWidget {
  const LookScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.text;
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);

    return AppScaffold(
      title: '',
      titleWidget: const FirstRunProgress(step: 2),
      leading: AppBarLeading.back,
      leadingStyle: IconSquareStyle.plain,
      actions: skipAction(() => finishFirstRun(context, ref)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xxs,
          AppSpace.screen,
          AppSpace.xl,
        ),
        children: [
          Semantics(
            header: true,
            child: Text(Strings.lookTitle, style: text.flowTitle),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(Strings.lookIntro, style: text.bodyMuted),
          const FlowSectionLabel(
            Strings.settingsTheme,
            top: 18,
            bottom: AppSpace.xs,
          ),
          Semantics(
            container: true,
            label: Strings.settingsTheme,
            child: ThemeChoiceList(
              selected: s.themeId,
              onChanged: repo.setThemeId,
            ),
          ),
          const FlowSectionLabel(
            Strings.settingsMode,
            top: 18,
            bottom: AppSpace.xs,
          ),
          FlowChoice<ModeSetting>(
            segments: const [
              (value: ModeSetting.light, label: Strings.modeLight),
              (value: ModeSetting.dark, label: Strings.modeDark),
              (value: ModeSetting.system, label: Strings.modeSystem),
            ],
            selected: s.mode,
            onChanged: repo.setMode,
          ),
          const FlowNote(Strings.modeHint),
        ],
      ),
      bottomBar: FlowBottomButton(
        bottom: AppSpace.xxl,
        child: AppButton.primary(
          label: Strings.continueLabel,
          height: AppSize.emptyButtonHeight,
          expand: true,
          onPressed: () => context.push(Routes.firstRunUnits),
        ),
      ),
    );
  }
}
