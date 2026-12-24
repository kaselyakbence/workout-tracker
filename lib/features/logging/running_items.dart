import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../core/relative_time.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/cardio.dart';
import '../../domain/running_items.dart';
import '../hold/hold_controller.dart';

/// The exercises and cardio activities in progress, by id, live (LIVE-1,
/// LIVE-2); `null` until the drafts are read, so a list never opens in one
/// order and jumps to another. Read only by the Exercises and Cardio
/// screens (LIVE-6).
final runningItemsProvider = Provider.autoDispose<Map<String, RunningItem>?>((
  ref,
) {
  final drafts = ref.watch(draftsProvider);
  // "yesterday" and the expiry move on while the app is in the background.
  ref.watch(resumeCountProvider);
  final hold = ref.watch(holdProvider);
  final retentionDays = ref.watch(
    currentSettingsProvider.select((s) => s.draftRetentionDays),
  );
  if (drafts.isLoading && !drafts.hasValue) return null;
  return RunningItems.of(
    drafts: drafts.value ?? const [],
    hold: hold,
    now: ZonedInstant.fromDateTime(ref.watch(clockProvider).now()),
    retentionDays: retentionDays,
  );
});

/// "In progress · 2 sets", "In progress · 12:30" or "In progress", with the
/// day when it was not started today (LIVE-3), in place of a list row's
/// category and last date.
class RunningText extends StatelessWidget {
  const RunningText(this.item, {super.key, required this.today});

  final RunningItem item;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final age = relativeAge(item.startedOn, today);
    final seconds = item.durationSeconds;
    final progress = seconds != null
        ? Strings.inProgressDuration(CardioDuration.format(seconds))
        : item.setCount > 0
        ? Strings.inProgressSets(item.setCount)
        : Strings.inProgress;
    return Text(
      age.unit == RelativeUnit.today
          ? progress
          : Strings.inProgressSince(progress, formatRelativeAge(age)),
      style: context.text.secondary.copyWith(color: context.tokens.primaryText),
    );
  }
}
