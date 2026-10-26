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
import '../../shared/widgets/segmented_tabs.dart';
import 'first_run_flow.dart';
import 'first_run_progress.dart';

/// First run, step 2: Units (60, RUN-3, RUN-4). Each choice writes the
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

    Widget label(String value, {double top = 26}) => Padding(
      padding: EdgeInsets.only(top: top, bottom: AppSpace.sm),
      child: Semantics(
        header: true,
        child: Text(value.toUpperCase(), style: text.sectionLabel),
      ),
    );
    Widget note(String value) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.xs, left: 2),
      child: Text(value, style: text.flowNote),
    );
    Widget choice<T>(
      List<Segment<T>> segments,
      T selected,
      ValueChanged<T> onChanged,
    ) => SegmentedTabs<T>(
      segments: segments,
      selected: selected,
      onChanged: onChanged,
      track: SegmentedTrack.tabs,
      segmentHeight: AppSize.flowSegment,
      labelStyle: text.segmentLarge,
    );

    return AppScaffold(
      title: '',
      titleWidget: const FirstRunProgress(step: 2),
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
          label(Strings.unitsWeight, top: 28),
          choice<WeightUnit>(
            [
              for (final u in WeightUnit.values)
                (value: u, label: Strings.unitLabel(u)),
            ],
            s.weightUnit,
            repo.setWeightUnit,
          ),
          note(Strings.unitsWeightNote),
          label(Strings.unitsDistance),
          choice<DistanceUnit>(
            [
              for (final u in DistanceUnit.values)
                (value: u, label: Strings.distanceLabel(u)),
            ],
            s.distanceUnit,
            repo.setDistanceUnit,
          ),
          label(Strings.unitsWeekStart),
          // Monday or Sunday only (D84), although board 60 draws Saturday.
          choice<WeekStart>(
            const [
              (value: WeekStart.mon, label: Strings.monday),
              (value: WeekStart.sun, label: Strings.sunday),
            ],
            s.weekStart,
            repo.setWeekStart,
          ),
          note(Strings.unitsWeekStartNote),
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
