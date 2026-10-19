import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/streaks.dart';
import '../providers.dart';

/// A streak banner waiting to be shown on Home (STREAK-4): the streak in
/// weeks and the start date of the week it is for.
typedef PendingStreakBanner = ({int weeks, LocalDate week});

final streakBannerProvider =
    NotifierProvider<StreakBannerController, PendingStreakBanner?>(
      StreakBannerController.new,
    );

/// Raises the streak banner after an exercise is finished and Home shows
/// it (STREAK-4). The pending banner lives in memory; the week it was
/// shown for is stored when Home shows it, so it appears once per week.
class StreakBannerController extends Notifier<PendingStreakBanner?> {
  StreakBannerController([this._initial]);

  /// A banner to start with (the debug `streak` profile).
  final PendingStreakBanner? _initial;

  /// The banner disappears by itself this long after Home shows it.
  static const showFor = Duration(seconds: 5);

  Timer? _timer;

  @override
  PendingStreakBanner? build() {
    ref.onDispose(() => _timer?.cancel());
    return _initial;
  }

  /// Checks whether finishing [entryId] made the current week qualify for
  /// the first time with a streak of at least 2 (`StreakRules.banner`).
  Future<void> checkAfterFinish(String entryId) async {
    final today = ZonedInstant.fromDateTime(
      ref.read(clockProvider).now(),
    ).localDate;
    final weekStart = ref.read(currentSettingsProvider).weekStart;
    final settings = ref.read(settingsRepositoryProvider);
    final weeks = StreakRules.banner(
      entries: await ref.read(statisticsRepositoryProvider).finishedInstants(),
      finishedEntryId: entryId,
      today: today,
      weekStart: weekStart,
      lastShownWeek: await settings.streakBannerWeek(),
    );
    if (weeks != null) {
      state = (weeks: weeks, week: Weeks.startOf(today, weekStart));
    }
  }

  /// Puts [banner] up as pending (the debug `streak` profile and
  /// screenshots); the app raises it through [checkAfterFinish].
  void raise(PendingStreakBanner banner) => state = banner;

  /// Home showed [banner]: remember its week so it is not shown again,
  /// and dismiss it after [showFor], even if Home is left meanwhile.
  Future<void> shown(PendingStreakBanner banner) {
    _timer?.cancel();
    _timer = Timer(showFor, () {
      if (state == banner) dismiss();
    });
    return ref
        .read(settingsRepositoryProvider)
        .setStreakBannerWeek(banner.week);
  }

  /// Tapped, or [showFor] passed.
  void dismiss() {
    _timer?.cancel();
    _timer = null;
    state = null;
  }
}

/// Finishes the draft [entryId] (LOG-6, DRAFT-6 "Save as finished") and
/// raises the streak banner when it qualifies (STREAK-4). Every way of
/// finishing an exercise goes through here.
Future<void> finishEntry(WidgetRef ref, String entryId) async {
  await ref.read(entryRepositoryProvider).finishDraft(entryId);
  await ref.read(streakBannerProvider.notifier).checkAfterFinish(entryId);
}
