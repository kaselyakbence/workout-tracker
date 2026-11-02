import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../core/units.dart';
import '../../data/providers.dart';
import '../../domain/settings/app_settings.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/icon_square_button.dart';
import 'first_run_flow.dart';
import 'first_run_progress.dart';

/// First run, step 3: Units (60, RUN-3, RUN-4, RUN-9). Each choice writes the
/// setting Settings shows, straight away, so Skip, Continue and Back all
/// keep what is selected. A fresh install starts from the region's
/// choices (written at the first launch, `InstallRules`); a replay from
/// the current settings.
class UnitsScreen extends ConsumerWidget {
  const UnitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.text;
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(settingsRepositoryProvider);

    return AppScaffold(
      title: '',
      titleWidget: const FirstRunProgress(step: 3),
      leading: AppBarLeading.back,
      leadingStyle: IconSquareStyle.plain,
      actions: skipAction(() => finishFirstRun(context, ref)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xl,
          AppSpace.screen,
          AppSpace.xl,
        ),
        children: [
          Semantics(
            header: true,
            child: Text(Strings.unitsTitle, style: text.flowTitle),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(Strings.unitsIntro, style: text.bodyMuted),
          const FlowSectionLabel(Strings.unitsWeight, top: 28),
          FlowChoice<WeightUnit>(
            segments: [
              for (final u in WeightUnit.values)
                (value: u, label: Strings.unitLabel(u)),
            ],
            selected: s.weightUnit,
            onChanged: repo.setWeightUnit,
          ),
          const FlowNote(Strings.unitsWeightNote),
          const FlowSectionLabel(Strings.unitsDistance),
          FlowChoice<DistanceUnit>(
            segments: [
              for (final u in DistanceUnit.values)
                (value: u, label: Strings.distanceLabel(u)),
            ],
            selected: s.distanceUnit,
            onChanged: repo.setDistanceUnit,
          ),
          const FlowSectionLabel(Strings.unitsWeekStart),
          // Monday or Sunday only (D84), although board 60 draws Saturday.
          FlowChoice<WeekStart>(
            segments: const [
              (value: WeekStart.mon, label: Strings.monday),
              (value: WeekStart.sun, label: Strings.sunday),
            ],
            selected: s.weekStart,
            onChanged: repo.setWeekStart,
          ),
          const FlowNote(Strings.unitsWeekStartNote),
        ],
      ),
      bottomBar: FlowBottomButton(
        child: AppButton.primary(
          label: Strings.continueLabel,
          height: AppSize.emptyButtonHeight,
          expand: true,
          onPressed: () => context.push(Routes.firstRunStart),
        ),
      ),
    );
  }
}
