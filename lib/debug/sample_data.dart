import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../core/time.dart';
import '../core/units.dart';
import '../data/database/app_database.dart';
import '../data/repositories/drift_body_measurement_repository.dart';
import '../data/repositories/drift_cardio_field_repository.dart';
import '../data/repositories/drift_category_repository.dart';
import '../data/repositories/drift_entry_repository.dart';
import '../data/repositories/drift_exercise_repository.dart';
import '../data/repositories/drift_install_state_repository.dart';
import '../data/repositories/drift_routine_completion_repository.dart';
import '../data/repositories/drift_routine_repository.dart';
import '../data/repositories/drift_run_repository.dart';
import '../data/repositories/drift_settings_repository.dart';
import '../domain/first_run.dart';
import '../domain/hints.dart';
import '../domain/hold.dart';
import '../domain/models/models.dart';
import '../domain/settings/app_settings.dart';
import '../domain/settings/appearance.dart';
import 'debug_clock.dart';
import 'perf_seed.dart';
import 'weight_sample.dart';

/// Seeder profiles from docs/WIREFRAME_SAMPLE_DATA.md, plus `logEmpty`
/// (`empty` with the "Incline Dumbbell Press" exercise that screen 18 asks
/// to create in the app) and `perf`.
/// `routineRun` is the appendix's "routine-run" (screens 31, 34 to 36);
/// `routineLog` is `log` with an all-To-do Push day run (screen 38).
/// `logChanged` is `log` with the draft's time changed (screens 41, 42).
/// `plainHome` is "plain-home" (screen 53: `base` without the Core day
/// completion); `routineFresh` is "routine-fresh" (screen 43).
enum SampleProfile {
  base,
  log,
  logChanged,
  graph,
  empty,
  logEmpty,
  perf,
  routineRun,
  routineLog,
  plainHome,
  routineFresh,

  /// Screen 39: `base` (the wireframe's numbers are placeholders).
  stats,

  /// Screen 40 (sprint 4 appendix 1): `base` without this week's
  /// workouts and the 8 Sep entry, plus a Tuesday Squat in the other
  /// trained weeks of the window and an older 9-week run. The pill reads
  /// "4 week streak"; the sheet shows best 9 weeks, "8 of 12" and this
  /// week open.
  streak,

  /// Screen 83 (sprint 5 appendix 1): `base` plus a Tuesday Squat in each
  /// week of the window it leaves empty, so all 12 weeks are trained, this
  /// week included: "12 weeks", best 12, "12 of 12" (FIX-39).
  streakPerfect,

  /// The negative case: `streakPerfect` without this week's workouts, so
  /// "11 of 12" with an open dot and no perfect state.
  streakPerfectOpen,

  /// Screens 63, 64 (sprint 4 appendix 3): Bench Press (Chest) and Back
  /// Squat (Legs), categories Chest, Back, Biceps, Legs and Abs; nothing
  /// else. Gym basics reads "22 new"; the preview 22, 6, 4, 2, 2.
  presets,

  /// Screens 59 to 62 (sprint 4 appendix 2): a fresh install, empty, kg,
  /// km and Monday, with `firstRunDone = false`.
  firstRun,

  /// Hint profiles (sprint 4 appendix 4). Every other profile has H1 to H5
  /// seen and the last export on 21 Sep 2026 (appendix 5), so no hint
  /// shows. 65: `log` with one unfinished set and no hint seen.
  hintFirstSet,

  /// 68: `hintFirstSet` with H1 seen.
  hintDate,

  /// 69, 66, 67: `base` with only H3, H4 or H5 unseen. The boards draw
  /// `base` (the banner, three entries, a 4-week pill), so these use it
  /// rather than the appendix's one-exercise and first-week examples.
  hintUnfinished,
  hintSwipe,
  hintStreak,

  /// 70: `base`, never exported (and 14 days since the first launch).
  hintBackup,

  /// 71: `base`, last export 6 Jul 2026 (14 weeks before the clock).
  hintBackupOld,

  /// Tools and Import / Export never exported (appendix 5).
  neverExported,

  /// Screen 81's Support row (sprint 5 appendix 5): `base` with the
  /// sample-ad counter at 2 today (`base` itself is 0), at 3 today (the
  /// cap, the row disabled) and at 3 yesterday (so today it is 0).
  supportTwo,
  supportCapped,
  supportYesterday,

  /// Screens 105 and 107 (sprint 7 appendix 1): `base` with Bench Press in
  /// kg and its 20 Oct and 3 Nov sessions moved five weeks back (15 and 29
  /// Sep, Q75), so 29 Sep's first set holds Heaviest 62.5 kg × 8 and Best
  /// set volume 500 kg; and a Kettlebell Halo session on 5 Oct (8 × 15 lb),
  /// so today's Halo and Ab Machine sets carry the RECORD mark on Home.
  records,

  /// Screen 104: `base` with Bench Press in kg, the 15 Sep session only,
  /// and today's draft of the 29 Sep sets: Finish exercise shows the
  /// new-record sheet (62.5 kg × 8 was 60 kg × 8, 500 kg was 480 kg).
  recordFinish,

  /// Screens 106 and 109 (sprint 7 appendix 1): only the Records screen's
  /// exercises, each with an earlier session it beat: Bench Press, Squat,
  /// Pull-Up (Reps only), Triceps Press and Pectoral Fly Rear, in kg, and a
  /// hidden Leg Press with records (never listed, A89). Dated 23 days
  /// earlier (Q75), so 3 Nov is Sun 11 Oct and 29 Oct is Tue 6 Oct: both
  /// NEW; the others are older.
  recordsList,

  /// Screens 1 and 36 after the N58 fix (sprint 8 appendix 1, FIX-58): the
  /// Pull routine run with six strength sessions (24 sets, 14:08 to 14:58)
  /// and Incline walking first written and saved at 19:28 in the same run,
  /// finished at 19:30. Dated Sun 11 Oct, yesterday for the fixed Clock
  /// (the appendix's own Clock is Tue 1 Dec; shifted as Q75 did). kg, km.
  homeLateSave,

  /// Screens 114 to 119 (sprint 8 appendix 2, WARN-1 to WARN-10), in kg
  /// and km: Bench Press with 5 finished sessions (heaviest 60, 57.5, 60,
  /// 62.5, 60 kg) and a draft of 3 sets, Push-Up (Reps only, best 12, 10,
  /// 12, 14, 12) with a draft of 3, Treadmill (5 sessions of about 30
  /// minutes; Distance, Speed, Incline as board 117 draws them) and body
  /// weights 72, 72.5, 71.8, 72.3, 72. The newest Bench Press session (Fri
  /// 9 Oct, 11:56; the appendix's 21 Nov moved before the fixed Clock, as
  /// Q75) has 8, 8, 6, 6 reps at 60 kg for the Edit session board (119).
  unusual,

  /// Screens 133 to 137 and 145 to 150 (sprint 8 appendix 3, TIME-1 to
  /// TIME-4, TIME-14), in kg: Plank (Time only, goal 1:00) with today's
  /// draft 0:45, 0:50, 0:40 and two finished sessions (Wed 7 and Fri 9
  /// Oct); Weighted Plank (Time and weight, goal 1:00) with today's draft
  /// 0:45 x 10, 0:40 x 10, 0:30 x 12.5 kg; Dead Hang (Time only, no
  /// target) with today's draft 0:45, 0:50, 0:40; Bench Press (Reps and
  /// weight) and Push-Up (Reps only, weight off) with three finished
  /// sessions each, for the Edit exercise boards and TIME-3 (Push-Up's
  /// weight turned on in a test).
  timed,

  /// Screens 155 to 163 (sprint 8 appendix 5, INT-1 to INT-12), in kg and
  /// km, on the appendix's own Clock ([intervalsNow], Thu 3 Dec 2026,
  /// 19:45): Stairmaster (Level per interval; Calories and the custom
  /// Floors whole session) with an old session on Sun 11 Oct, 18:05
  /// (25:00, Level 8, 280 kcal, 52 floors; no intervals) and three older
  /// ones of about 13 minutes (the WARN-7 reference: usual 13 min). Today's
  /// session (19:40) is a draft: [intervalsEmpty] with the cards at 01:00
  /// and Level 6 and nothing added (155), [intervalsOne] with 01:00 · Level
  /// 6 added (156), [intervalsThree] with the Stairmaster example (157,
  /// 158) and [intervalsLong] with the last interval at 100:00 (159);
  /// [intervalsHistory] has it finished with 142 kcal and 38 floors (160
  /// to 163).
  intervalsEmpty,
  intervalsOne,
  intervalsThree,
  intervalsLong,
  intervalsHistory,

  /// Screens 164 to 169 (sprint 8 appendix 6, SSET-1 to SSET-10), in kg:
  /// the routine "Upper day" (Bench Press, Pull-Up, Overhead Press,
  /// Lateral Raise) with Bench Press and Pull-Up linked (164), and with
  /// nothing linked in [supersetEditNone] (169). Each exercise has a
  /// finished session on Fri 9 Oct (the run's "last" lines).
  supersetEdit,
  supersetEditNone,

  /// A group of 4 (Bench Press to Lateral Raise), Back Squat after it (its
  /// link would be a fifth: disabled) and Treadmill, cardio, last (no
  /// link).
  supersetFour,

  /// Screens 165 and 166: "Upper day" started at 17:00 (the fixed Clock),
  /// Round 1 done on Bench Press (8 × 60 kg, a draft), Pull-Up next.
  supersetRun,

  /// Screen 167: Round 1 of both done (Bench Press 8 × 60, Pull-Up 8);
  /// the capture runs the rest timer at 01:12.
  supersetRest,

  /// Screen 168, on the appendix's own Clock ([intervalsNow], Thu 3 Dec
  /// 2026, 19:45): Bench Press and Pull-Up finished as one superset at
  /// 19:40 (3 × 8 × 60 kg, 3 × 8), and an ordinary Bench Press session on
  /// Mon 23 Nov (8, 8, 6, 6, 6 × 60 kg).
  supersetHistory,

  /// SSET-7: Pull-Up and Plank (Time only, goal 1:00) linked in "Core
  /// day", started at 17:00, Round 1 done on Pull-Up.
  supersetTimed,

  /// Sprint 9 appendix 1, on its own Clock ([coreDayNow], Mon 12 Oct 2026,
  /// 17:50): "Core day" finished from 17:05 to 17:47, rated 4 with a note.
  /// On Mon 5 Oct an older Core day, saved without a run link (RATE-12).
  coreRated,

  /// `coreRated` with today's run unrated: the rating page (170, 171) is
  /// `/finished/@Core day/rate`.
  coreUnrated,

  /// `coreRated` with the note and no score.
  coreNoteOnly,

  /// Sprint 9 appendix 2, on its own Clock ([dayNow], Mon 12 Oct 2026,
  /// 20:15): Core day (rated 4), Push day (19:10 to 20:05, unrated) and two
  /// exercises without a routine (178, 180).
  dayTwoRoutines,

  /// [dayTwoRoutines] without Push day (177).
  dayRoutineOther,

  /// Only the two exercises without a routine (179).
  dayOtherOnly,

  /// Push day at 07:00 and Core day at 18:00: two cards in the Calendar,
  /// only Core day on Home (HOME-14).
  dayFarApart,

  /// Core day twice: 17:05 (rated 4) and 19:10 (unrated).
  daySameTwice,

  /// A cardio session inside Core day and one without a routine.
  dayCardio,

  /// Screens 184 to 186 (sprint 9 appendix 4), on its own Clock
  /// ([runningNow], Wed 23 Dec 2026, 18:30): "Pull day" in progress with 2
  /// of 4 done, Face Pull a draft of today with 2 sets, Bench Press one of
  /// yesterday with 3, and an unfinished Treadmill session of 12:30.
  runningItems,

  /// [runningItems] with Plank's stopwatch running before its first set
  /// ("In progress"). The app opens on the stopwatch (TIME-13): minimize
  /// it to see the list.
  runningHold,

  /// Screen 194 (sprint 9 appendix 7), on its own Clock ([runOrderNow]):
  /// "Legs + Core" started at 21:02, the second exercise finished first.
  runOrderFirst,

  /// Screen 195: Leg Press, Ab Machine and Leg Extension finished in that
  /// order, Booty Booster skipped.
  runOrderLater,

  /// [runOrderLater] with Leg Extension and Leg Curl linked: only one of
  /// them is finished, so the block stays among those to do (ROUT-22).
  runOrderSuperset,

  /// Screen 193 (sprint 9 appendix 6), on [runningNow]: its 61 workouts by
  /// week and its Most trained counts (the sums above them are the board's
  /// own and are not reproduced).
  statisticsSwitch,

  /// Screens 187 to 189 (sprint 9 appendix 5), on its own Clock
  /// ([weightNow], Wed 23 Dec 2026, 20:20), in kg: the last four weights of
  /// `weight_sample.csv`; the newest entry has Body fat 20.8 and Muscle
  /// mass 42.1, the one before it Waist 84. A new entry opens with four
  /// cards (188); with Waist removed it is board 187.
  weightCards,

  /// [weightCards] with "Biceps (cm)" in the third last entry: five cards.
  weightCustom,

  /// Screen 192: no entry at all, in kg, on [weightNow].
  weightFirst,

  /// Screens 190 and 191, on [weightNow]: the 145 weights of
  /// `weight_sample.csv` with the measurements of [weightCards].
  weightGraph,

  /// More than two years of weights every 4 days (points by month under
  /// All), Body fat every 40 days (one in the last month) and "Biceps" in
  /// cm and in (none in the last 3 months), on [weightNow].
  weightYears,
}

/// The fixed "now" for screenshots: Mon 12 Oct 2026, 17:00 (local).
final sampleNow = DateTime(2026, 10, 12, 17);

/// The interval profiles' own Clock (appendix 5): Thu 3 Dec 2026, 19:45.
final intervalsNow = DateTime(2026, 12, 3, 19, 45);

/// The rated routine's own Clock (sprint 9 appendix 1): Mon 12 Oct 2026,
/// 17:50.
final coreDayNow = DateTime(2026, 10, 12, 17, 50);

/// The several-workouts-a-day profiles' own Clock (sprint 9 appendix 2):
/// Mon 12 Oct 2026, 20:15.
final dayNow = DateTime(2026, 10, 12, 20, 15);

/// The running items' own Clock (sprint 9 appendix 4): Wed 23 Dec 2026,
/// 18:30.
final runningNow = DateTime(2026, 12, 23, 18, 30);

/// The run order's own Clock (sprint 9 appendix 7 names only the start,
/// 21:02): Wed 23 Dec 2026, 21:45.
final runOrderNow = DateTime(2026, 12, 23, 21, 45);

/// The Weight page's own Clock (sprint 9 appendix 5): Wed 23 Dec 2026,
/// 20:20.
final weightNow = DateTime(2026, 12, 23, 20, 20);

/// The fixed "now" a profile is drawn at: [intervalsNow] for the interval
/// profiles, [coreDayNow] for the rated routine, [dayNow] for several
/// workouts on one day, [runningNow] and [runOrderNow] for the running
/// items and the run order, else [sampleNow].
DateTime profileNow(SampleProfile profile) => switch (profile) {
  SampleProfile.intervalsEmpty ||
  SampleProfile.intervalsOne ||
  SampleProfile.intervalsThree ||
  SampleProfile.intervalsLong ||
  SampleProfile.intervalsHistory ||
  SampleProfile.supersetHistory => intervalsNow,
  SampleProfile.coreRated ||
  SampleProfile.coreUnrated ||
  SampleProfile.coreNoteOnly => coreDayNow,
  SampleProfile.dayTwoRoutines ||
  SampleProfile.dayRoutineOther ||
  SampleProfile.dayOtherOnly ||
  SampleProfile.dayFarApart ||
  SampleProfile.daySameTwice ||
  SampleProfile.dayCardio => dayNow,
  SampleProfile.runningItems ||
  SampleProfile.runningHold ||
  SampleProfile.statisticsSwitch => runningNow,
  SampleProfile.runOrderFirst ||
  SampleProfile.runOrderLater ||
  SampleProfile.runOrderSuperset => runOrderNow,
  SampleProfile.weightCards ||
  SampleProfile.weightCustom ||
  SampleProfile.weightFirst ||
  SampleProfile.weightGraph ||
  SampleProfile.weightYears => weightNow,
  _ => sampleNow,
};

/// Europe/Berlin rules (CET/CEST), so sample instants carry the offsets the
/// wireframe data implies regardless of the host machine's zone.
final class BerlinZone implements TimeZoneRules {
  const BerlinZone();

  /// Last Sunday of [month] at 01:00 UTC (EU switch time).
  static int _switchUtc(int year, int month) {
    var d = DateTime.utc(year, month + 1, 0, 1);
    while (d.weekday != DateTime.sunday) {
      d = d.subtract(const Duration(days: 1));
    }
    return d.millisecondsSinceEpoch;
  }

  @override
  ZonedInstant fromWallClock(DateTime w) {
    final wall = DateTime.utc(
      w.year,
      w.month,
      w.day,
      w.hour,
      w.minute,
    ).millisecondsSinceEpoch;
    final summerStart = _switchUtc(w.year, 3);
    final summerEnd = _switchUtc(w.year, 10);
    final asSummer = wall - 120 * 60000;
    if (asSummer >= summerStart && asSummer < summerEnd) {
      return ZonedInstant(asSummer, 120);
    }
    return ZonedInstant(wall - 60 * 60000, 60);
  }
}

/// **Debug only.** Fills [db] with a sample profile. Refuses to run in
/// release builds; production code never imports this file.
Future<void> seedSampleProfile(AppDatabase db, SampleProfile profile) async {
  if (!kDebugMode) throw StateError('Sample data is debug-only.');
  final settings = DriftSettingsRepository(db);
  await settings.setMode(ModeSetting.dark);
  await settings.setWeightUnit(WeightUnit.lb);
  await settings.setRestSeconds(105);
  await settings.setDraftRetentionDays(3);
  await settings.setWeekStart(WeekStart.mon);

  switch (profile) {
    case SampleProfile.empty:
      return;
    case SampleProfile.firstRun:
      await DriftInstallStateRepository(db).prepare(
        freshDatabase: true,
        nowMillis: sampleNow.millisecondsSinceEpoch,
        region: RegionDefaults.of(null),
      );
      return;
    case SampleProfile.presets:
      final clock = SettableClock(sampleNow);
      final categories = DriftCategoryRepository(db, clock);
      final ids = {
        for (final n in ['Chest', 'Back', 'Biceps', 'Legs', 'Abs'])
          n: (await categories.create(n)).id,
      };
      final exercises = DriftExerciseRepository(db, clock);
      await exercises.create(name: 'Bench Press', categoryId: ids['Chest']);
      await exercises.create(name: 'Back Squat', categoryId: ids['Legs']);
      return;
    case SampleProfile.logEmpty:
      await DriftExerciseRepository(
        db,
        SettableClock(sampleNow),
      ).create(name: 'Incline Dumbbell Press');
      return;
    case SampleProfile.perf:
      await settings.setWeightUnit(WeightUnit.kg);
      await seedDemoData(db, now: sampleNow);
      return;
    case SampleProfile.homeLateSave:
      await settings.setWeightUnit(WeightUnit.kg);
      await settings.setDistanceUnit(DistanceUnit.km);
      await _seedHomeLateSave(db);
    case SampleProfile.unusual:
      await settings.setWeightUnit(WeightUnit.kg);
      await settings.setDistanceUnit(DistanceUnit.km);
      await _seedUnusual(db);
    case SampleProfile.timed:
      await settings.setWeightUnit(WeightUnit.kg);
      await settings.setDistanceUnit(DistanceUnit.km);
      await _seedTimed(db);
    case SampleProfile.intervalsEmpty ||
        SampleProfile.intervalsOne ||
        SampleProfile.intervalsThree ||
        SampleProfile.intervalsLong ||
        SampleProfile.intervalsHistory:
      await settings.setWeightUnit(WeightUnit.kg);
      await settings.setDistanceUnit(DistanceUnit.km);
      await _seedIntervals(db, profile);
    case SampleProfile.supersetEdit ||
        SampleProfile.supersetEditNone ||
        SampleProfile.supersetFour ||
        SampleProfile.supersetRun ||
        SampleProfile.supersetRest ||
        SampleProfile.supersetHistory ||
        SampleProfile.supersetTimed:
      await settings.setWeightUnit(WeightUnit.kg);
      await settings.setDistanceUnit(DistanceUnit.km);
      await _seedSupersets(db, profile);
    case SampleProfile.coreRated ||
        SampleProfile.coreUnrated ||
        SampleProfile.coreNoteOnly ||
        SampleProfile.dayTwoRoutines ||
        SampleProfile.dayRoutineOther ||
        SampleProfile.dayOtherOnly ||
        SampleProfile.dayFarApart ||
        SampleProfile.daySameTwice ||
        SampleProfile.dayCardio:
      await settings.setWeightUnit(WeightUnit.kg);
      await settings.setDistanceUnit(DistanceUnit.km);
      await _seedCoreDay(db, profile);
    case SampleProfile.runningItems || SampleProfile.runningHold:
      await settings.setWeightUnit(WeightUnit.kg);
      await settings.setDistanceUnit(DistanceUnit.km);
      await _seedRunning(db, profile);
    case SampleProfile.statisticsSwitch:
      await settings.setWeightUnit(WeightUnit.kg);
      await _seedStatisticsSwitch(db);
    case SampleProfile.weightCards ||
        SampleProfile.weightCustom ||
        SampleProfile.weightFirst:
      await settings.setWeightUnit(WeightUnit.kg);
      if (profile != SampleProfile.weightFirst) {
        await _seedWeightCards(
          db,
          custom: profile == SampleProfile.weightCustom,
        );
      }
    case SampleProfile.weightGraph:
      await settings.setWeightUnit(WeightUnit.kg);
      // The last four are the cards' (the same weights).
      await _seedWeights(db, [
        for (final (month, day, kg) in weightSample.take(
          weightSample.length - 4,
        ))
          (at: DateTime(2026, month, day, 7, 30), kg: kg, fat: null, extra: []),
      ]);
      await _seedWeightCards(db, custom: false);
    case SampleProfile.weightYears:
      await settings.setWeightUnit(WeightUnit.kg);
      await _seedWeights(db, _weightYears());
    case SampleProfile.runOrderFirst ||
        SampleProfile.runOrderLater ||
        SampleProfile.runOrderSuperset:
      await settings.setWeightUnit(WeightUnit.kg);
      await settings.setDistanceUnit(DistanceUnit.km);
      await _seedRunOrder(db, profile);
    case SampleProfile.base ||
        SampleProfile.log ||
        SampleProfile.logChanged ||
        SampleProfile.graph ||
        SampleProfile.routineRun ||
        SampleProfile.routineLog ||
        SampleProfile.plainHome ||
        SampleProfile.routineFresh ||
        SampleProfile.stats ||
        SampleProfile.streak ||
        SampleProfile.streakPerfect ||
        SampleProfile.streakPerfectOpen ||
        SampleProfile.hintFirstSet ||
        SampleProfile.hintDate ||
        SampleProfile.hintUnfinished ||
        SampleProfile.hintSwipe ||
        SampleProfile.hintStreak ||
        SampleProfile.hintBackup ||
        SampleProfile.hintBackupOld ||
        SampleProfile.neverExported ||
        SampleProfile.supportTwo ||
        SampleProfile.supportCapped ||
        SampleProfile.supportYesterday ||
        SampleProfile.records ||
        SampleProfile.recordFinish ||
        SampleProfile.recordsList:
      await _Seeder(db).run(profile);
  }
  await _seedTutorial(db, profile);
}

/// "Core day" of the sprint 9 appendix (screens 170 to 180): the run of
/// today through the real repositories, and the same routine a week ago
/// without a run link. The `day*` profiles add the day's other workouts.
Future<void> _seedCoreDay(AppDatabase db, SampleProfile profile) async {
  const zone = BerlinZone();
  ZonedInstant at(int day, int h, int m) =>
      zone.fromWallClock(DateTime(2026, 10, day, h, m));
  final clock = SettableClock(profileNow(profile));
  void now(ZonedInstant z) =>
      clock.set(DateTime.fromMillisecondsSinceEpoch(z.utcMillis));
  final entries = DriftEntryRepository(db, clock);
  final runs = DriftRunRepository(db);
  final completions = DriftRoutineCompletionRepository(db);
  final exercises = DriftExerciseRepository(db, clock);
  final abs = (await DriftCategoryRepository(db, clock).create('Abs')).id;
  final ids = {
    for (final n in ['Ab Machine', 'Kettlebell Halo', 'Landmine 180'])
      n: (await exercises.create(
        name: n,
        categoryId: abs,
        weightUnit: WeightUnit.kg,
      )).id,
  };
  final routines = DriftRoutineRepository(db, clock);
  final core = await routines.create(
    name: 'Core day',
    exerciseIds: ids.values.toList(),
  );

  Future<void> session(
    String name,
    ZonedInstant when,
    List<(int, double?)> sets,
  ) async {
    now(when);
    late EntryDetail d;
    for (final (reps, kg) in sets) {
      d = await entries.addDraftSet(
        exerciseId: ids[name]!,
        set: SetData(reps: reps, weightKg: kg),
        performedAt: when,
      );
    }
    await entries.finishDraft(d.entry.id);
  }

  final machine = List.filled(5, (15, 35.0));
  final halo = List.filled(5, (10, 12.0));
  await session('Ab Machine', at(5, 17, 15), machine);
  await session('Kettlebell Halo', at(5, 17, 27), halo);
  await session('Landmine 180', at(5, 17, 42), List.filled(5, (12, 20.0)));
  await completions.add(
    routineId: core.id,
    routineName: core.name,
    startedAtMillis: at(5, 17, 2).utcMillis,
    finishedAt: at(5, 17, 45),
  );

  Future<void> pushDay(int h, int m) async {
    for (final n in ['Bench Press', 'Overhead Press']) {
      ids[n] = (await exercises.create(name: n, weightUnit: WeightUnit.kg)).id;
    }
    final push = await routines.create(
      name: 'Push day',
      exerciseIds: [ids['Bench Press']!, ids['Overhead Press']!],
    );
    await runs.start(push.id, at: at(12, h, m));
    final bench = List.filled(4, (8, 60.0));
    await session('Bench Press', at(12, h, m + 28), bench);
    final press = List.filled(3, (10, 30.0));
    await session('Overhead Press', at(12, h, m + 42), press);
    await runs.finish(at: at(12, h, m + 55));
  }

  Future<void> cardio(
    String name,
    ZonedInstant when,
    int seconds, {
    bool inRun = false,
  }) async {
    final activity = await exercises.create(
      name: name,
      type: ExerciseType.cardio,
    );
    if (inRun) await runs.add(activity.id);
    now(when);
    final d = await entries.saveCardioDraft(
      exerciseId: activity.id,
      data: CardioData(durationSeconds: seconds),
      performedAt: when,
    );
    await entries.finishDraft(d.entry.id);
  }

  final far = profile == SampleProfile.dayFarApart;
  if (far) await pushDay(7, 0);
  if (profile != SampleProfile.dayOtherOnly) {
    // An evening run at 18:00 when the other one is far apart.
    final late = far ? 55 : 0;
    await runs.start(core.id, at: at(12, 17, 5 + late));
    await session('Ab Machine', at(12, 17, 19 + late), machine);
    await session('Kettlebell Halo', at(12, 17, 31 + late), halo);
    if (profile == SampleProfile.dayCardio) {
      await cardio('Rowing machine', at(12, 17, 38), 754, inRun: true);
    }
    // The last set is the record (22.5 kg).
    await session('Landmine 180', at(12, 17, 46 + late), [
      ...List.filled(3, (12, 20.0)),
      (10, 20.0),
      (10, 22.5),
    ]);
    final run = (await runs.finish(at: at(12, 17, 47 + late)))!;
    if (profile != SampleProfile.coreUnrated) {
      await completions.rate(
        run.id,
        rating: profile == SampleProfile.coreNoteOnly ? null : 4,
        note: coreDayNote,
      );
    }
  }
  if (profile == SampleProfile.dayTwoRoutines ||
      profile == SampleProfile.dayRoutineOther ||
      profile == SampleProfile.dayOtherOnly) {
    for (final n in ['Biceps Curl', 'Pull-Up']) {
      ids[n] = (await exercises.create(
        name: n,
        type: n == 'Pull-Up' ? ExerciseType.repsOnly : ExerciseType.repsWeight,
        weightUnit: WeightUnit.kg,
      )).id;
    }
    final curl = List.filled(3, (12, 12.0));
    await session('Biceps Curl', at(12, 18, 8), curl);
    await session('Pull-Up', at(12, 18, 20), [(8, null), (8, null), (6, null)]);
  }
  if (profile == SampleProfile.dayTwoRoutines) await pushDay(19, 10);
  if (profile == SampleProfile.daySameTwice) {
    await runs.start(core.id, at: at(12, 19, 10));
    await session('Ab Machine', at(12, 19, 24), machine.sublist(0, 3));
    await session('Kettlebell Halo', at(12, 19, 36), halo.sublist(0, 3));
    await runs.finish(at: at(12, 19, 40));
  }
  if (profile == SampleProfile.dayCardio) {
    await cardio('Treadmill', at(12, 18, 20), 1500);
  }
  clock.set(profileNow(profile));
}

/// The rated routine's note (sprint 9 appendix 1).
const coreDayNote =
    'Landmine felt strong. Halo was a bit heavy, but I kept the form.';

/// What the December profiles share: exercises by name, and sessions
/// logged through the real repositories at a wall-clock time.
final class _DecemberSeeder {
  _DecemberSeeder(AppDatabase db)
    : clock = SettableClock(runningNow),
      runs = DriftRunRepository(db),
      _db = db;

  final AppDatabase _db;
  final SettableClock clock;
  final DriftRunRepository runs;
  late final entries = DriftEntryRepository(_db, clock);
  late final exercises = DriftExerciseRepository(_db, clock);
  late final routines = DriftRoutineRepository(_db, clock);
  late final _categories = DriftCategoryRepository(_db, clock);
  final _categoryIds = <String, String>{};
  final ids = <String, String>{};

  ZonedInstant at(int day, int h, int m, {int month = 12}) =>
      const BerlinZone().fromWallClock(DateTime(2026, month, day, h, m));

  void _now(ZonedInstant z) =>
      clock.set(DateTime.fromMillisecondsSinceEpoch(z.utcMillis));

  Future<void> make(
    String name, {
    String? category,
    ExerciseType type = ExerciseType.repsWeight,
  }) async {
    if (category != null && !_categoryIds.containsKey(category)) {
      _categoryIds[category] = (await _categories.create(category)).id;
    }
    ids[name] = (await exercises.create(
      name: name,
      type: type,
      categoryId: _categoryIds[category],
      weightUnit: type == ExerciseType.repsWeight ? WeightUnit.kg : null,
      timeGoalSeconds: type == ExerciseType.timed ? 60 : null,
    )).id;
  }

  /// [count] sets of [reps] x [kg]; a draft unless [finish].
  Future<void> sets(
    String name,
    ZonedInstant when,
    int count,
    int reps,
    double kg, {
    bool finish = true,
  }) async {
    _now(when);
    late EntryDetail d;
    for (var k = 0; k < count; k++) {
      d = await entries.addDraftSet(
        exerciseId: ids[name]!,
        set: SetData(reps: reps, weightKg: kg),
        performedAt: when,
      );
    }
    if (finish) await entries.finishDraft(d.entry.id);
  }

  Future<void> cardio(
    String name,
    ZonedInstant when,
    int seconds, {
    bool finish = true,
  }) async {
    _now(when);
    final d = await entries.saveCardioDraft(
      exerciseId: ids[name]!,
      data: CardioData(durationSeconds: seconds),
      performedAt: when,
    );
    if (finish) await entries.finishDraft(d.entry.id);
  }

  Future<Routine> routine(
    String name,
    List<String> exercises, {
    Set<String> linkedNext = const {},
  }) => routines.create(
    name: name,
    exerciseIds: [for (final n in exercises) ids[n]!],
    linkedNext: {for (final n in linkedNext) ids[n]!},
  );
}

/// The running items (sprint 9 appendix 4, screens 184 to 186).
Future<void> _seedRunning(AppDatabase db, SampleProfile profile) async {
  final s = _DecemberSeeder(db);
  final at = s.at;
  for (final (name, category) in const [
    ('Bench Press', 'Chest'),
    ('Incline Press', 'Chest'),
    ('Cable Fly', 'Chest'),
    ('Rope Pushdown', 'Triceps'),
    ('Skull Crusher', 'Triceps'),
    ('Batwing Row', 'Back'),
    ('Lat Pulldown', 'Back'),
    ('Face Pull', 'Shoulders'),
    ('Biceps Cable Curl', 'Biceps'),
    ('Squat', 'Legs'),
    ('Leg Press', 'Legs'),
    ('Leg Curl', 'Legs'),
    ('Calf Raise', 'Legs'),
    ('Landmine 180', 'Abs'),
    ('Kettlebell Halo', 'Shoulders'),
    ('Ab Machine', 'Abs'),
  ]) {
    await s.make(name, category: category);
  }
  for (final n in ['Treadmill', 'Stairmaster', 'Rowing machine']) {
    await s.make(n, type: ExerciseType.cardio);
  }
  await s.routine('Push day', [
    'Bench Press',
    'Incline Press',
    'Cable Fly',
    'Rope Pushdown',
    'Skull Crusher',
  ]);
  final pull = await s.routine('Pull day', [
    'Batwing Row',
    'Lat Pulldown',
    'Face Pull',
    'Biceps Cable Curl',
  ]);
  await s.routine('Leg day', ['Squat', 'Leg Press', 'Leg Curl', 'Calf Raise']);

  // A workout in each of the four weeks: "4 week streak".
  await s.sets('Bench Press', at(3, 18, 0), 3, 8, 60);
  await s.sets('Bench Press', at(10, 18, 0), 3, 8, 60);
  await s.sets('Face Pull', at(16, 18, 0), 3, 12, 20);
  await s.sets('Bench Press', at(17, 18, 0), 3, 8, 60);
  await s.cardio('Treadmill', at(18, 18, 0), 2400);
  await s.sets('Ab Machine', at(21, 18, 0), 3, 15, 35);
  await s.sets('Kettlebell Halo', at(21, 18, 15), 3, 12, 12);
  await s.sets('Landmine 180', at(21, 18, 30), 3, 10, 22.5);
  await s.cardio('Stairmaster', at(22, 18, 0), 1500);
  // Yesterday's draft; today's run with its draft; Treadmill in between.
  await s.sets('Bench Press', at(22, 18, 40), 3, 8, 60, finish: false);
  await s.runs.start(pull.id, at: at(23, 17, 50));
  await s.sets('Batwing Row', at(23, 18, 2), 4, 10, 27.5);
  await s.sets('Lat Pulldown', at(23, 18, 14), 4, 10, 55);
  await s.cardio('Treadmill', at(23, 18, 16), 750, finish: false);
  await s.sets('Face Pull', at(23, 18, 26), 2, 12, 20, finish: false);
  if (profile == SampleProfile.runningHold) {
    await s.make('Plank', category: 'Abs', type: ExerciseType.timed);
    await DriftInstallStateRepository(db).setRunningHold(
      Hold(
        exerciseId: s.ids['Plank']!,
        startedAtMillis: at(23, 18, 29).utcMillis,
        goalSeconds: 0,
        setNumber: 1,
      ).encode(),
    );
  }
  s.clock.set(runningNow);
}

/// The order in a running routine (sprint 9 appendix 7, screens 194, 195).
Future<void> _seedRunOrder(AppDatabase db, SampleProfile profile) async {
  final s = _DecemberSeeder(db);
  final at = s.at;
  const exercises = [
    ('Ab Machine', 'Core', 12, 70.3),
    ('Horizontal Seated Leg Press', 'Leg', 10, 79.0),
    ('Landmine 180', 'Core', 6, 7.5),
    ('Booty Booster', 'Leg', 10, 42.7),
    ('Leg Extension', 'Leg', 10, 45.0),
    ('Leg Curl', 'Leg', 10, 45.0),
    ('Standing Calf Raise', 'Leg', 10, 60.0),
  ];
  for (final (k, (name, category, reps, kg)) in exercises.indexed) {
    await s.make(name, category: category);
    await s.sets(name, at(16, 21, 5 * k), 3, reps, kg);
  }
  final routine = await s.routine(
    'Legs + Core',
    [for (final (name, _, _, _) in exercises) name],
    linkedNext: profile == SampleProfile.runOrderSuperset
        ? {'Leg Extension'}
        : const {},
  );
  await s.runs.start(routine.id, at: at(23, 21, 2));
  await s.sets('Horizontal Seated Leg Press', at(23, 21, 14), 4, 10, 79);
  if (profile != SampleProfile.runOrderFirst) {
    await s.sets('Ab Machine', at(23, 21, 24), 3, 12, 70.3);
    await s.sets('Leg Extension', at(23, 21, 36), 4, 10, 45);
    final run = (await s.runs.active())!.run;
    await s.runs.setSkipped(
      run.items.firstWhere((i) => i.exerciseId == s.ids['Booty Booster']).id,
      skipped: true,
    );
  }
  s.clock.set(runOrderNow);
}

/// Screen 193: 13 weeks from Mon 28 Sep 2026, a workout a day from each
/// Monday on, and the five exercises spread over the 61 workouts.
Future<void> _seedStatisticsSwitch(AppDatabase db) async {
  final s = _DecemberSeeder(db);
  const perWeek = [5, 5, 5, 7, 1, 4, 5, 5, 6, 5, 6, 6, 1];
  final days = [
    for (final (week, count) in perWeek.indexed)
      for (var day = 0; day < count; day++) 28 + 7 * week + day,
  ];
  var next = 0;
  for (final (name, category, times) in const [
    ('Scott Curler', 'Biceps', 19),
    ('Ab Machine', 'Abs', 18),
    ('Rope Pushdown', 'Triceps', 18),
    ('Lat Pulldown', 'Back', 17),
    ('Leg Press', 'Legs', 15),
  ]) {
    await s.make(name, category: category);
    for (var k = 0; k < times; k++, next++) {
      // The day counts on from September (31 Sep is 1 Oct).
      final when = s.at(days[next % days.length], 18, 0, month: 9);
      await s.sets(name, when, 3, 10, 40);
    }
  }
  s.clock.set(runningNow);
}

typedef _Weight = ({
  DateTime at,
  double kg,
  double? fat,
  List<MeasurementValue> extra,
});

/// 256 made-up entries, 5 Mar 2024 to 20 Dec 2026: a slow fall with waves.
List<_Weight> _weightYears() {
  double round1(double v) => (v * 10).roundToDouble() / 10;
  return [
    for (var i = 0; i < 256; i++)
      (
        at: DateTime(2024, 3, 5 + 4 * i, 7, 30),
        kg: round1(86 - i * 0.045 + 1.6 * math.sin(i / 14)),
        fat: i % 10 == 0 ? round1(24 - i * 0.02) : null,
        extra: [
          if (i % 25 == 0 && i < 250) ...[
            MeasurementValue(
              kind: MeasurementKind.custom,
              value: round1(34 + i * 0.01),
              name: 'Biceps',
              unit: 'cm',
            ),
            MeasurementValue(
              kind: MeasurementKind.custom,
              value: round1(13.4 + i * 0.004),
              name: 'Biceps',
              unit: 'in',
            ),
          ],
        ],
      ),
  ];
}

Future<void> _seedWeights(AppDatabase db, List<_Weight> entries) async {
  final body = DriftBodyMeasurementRepository(db);
  // One transaction: hundreds of single writes are slow in the captures.
  await db.transaction(() async {
    for (final e in entries) {
      await body.add(
        BodyMeasurementInput(
          measuredAt: const BerlinZone().fromWallClock(e.at),
          weightKg: e.kg,
          bodyFatPercent: e.fat,
          values: e.extra,
        ),
      );
    }
  });
}

/// [SampleProfile.weightCards] and [SampleProfile.weightCustom].
Future<void> _seedWeightCards(AppDatabase db, {required bool custom}) async {
  final body = DriftBodyMeasurementRepository(db);
  for (final (day, kg, fat, values) in [
    (16, 75.7, null, const <MeasurementValue>[]),
    (
      18,
      75.6,
      null,
      [
        if (custom)
          const MeasurementValue(
            kind: MeasurementKind.custom,
            value: 35.5,
            name: 'Biceps',
            unit: 'cm',
          ),
      ],
    ),
    (
      21,
      76.4,
      null,
      const [MeasurementValue(kind: MeasurementKind.waistCm, value: 84)],
    ),
    (
      23,
      76.6,
      20.8,
      const [
        MeasurementValue(kind: MeasurementKind.muscleMassPercent, value: 42.1),
      ],
    ),
  ]) {
    await body.add(
      BodyMeasurementInput(
        measuredAt: const BerlinZone().fromWallClock(
          DateTime(2026, 12, day, 7, 30),
        ),
        weightKg: kg,
        bodyFatPercent: fat,
        values: values,
      ),
    );
  }
}

/// The superset profiles (appendix 6, screens 164 to 169).
Future<void> _seedSupersets(AppDatabase db, SampleProfile profile) async {
  const zone = BerlinZone();
  ZonedInstant at(int month, int day, int h, int m) =>
      zone.fromWallClock(DateTime(2026, month, day, h, m));
  final clock = SettableClock(profileNow(profile));
  void now(ZonedInstant z) =>
      clock.set(DateTime.fromMillisecondsSinceEpoch(z.utcMillis));
  final exercises = DriftExerciseRepository(db, clock);
  final entries = DriftEntryRepository(db, clock);
  final categories = DriftCategoryRepository(db, clock);
  final routines = DriftRoutineRepository(db, clock);
  final runs = DriftRunRepository(db);
  final cat = {
    for (final n in ['Chest', 'Back', 'Shoulders', 'Legs', 'Abs'])
      n: (await categories.create(n)).id,
  };
  Future<Exercise> make(
    String name,
    String category, {
    ExerciseType type = ExerciseType.repsWeight,
  }) => exercises.create(
    name: name,
    type: type,
    categoryId: cat[category],
    weightUnit: type == ExerciseType.repsWeight ? WeightUnit.kg : null,
    timeGoalSeconds: type == ExerciseType.timed ? 60 : null,
  );
  Future<EntryDetail> sets(
    Exercise e,
    ZonedInstant when,
    List<SetData> data,
  ) async {
    now(when);
    late EntryDetail d;
    for (final set in data) {
      d = await entries.addDraftSet(
        exerciseId: e.id,
        set: set,
        performedAt: when,
      );
    }
    return d;
  }

  final bench = await make('Bench Press', 'Chest');
  final pullUp = await make('Pull-Up', 'Back', type: ExerciseType.repsOnly);
  const bench8 = SetData(reps: 8, weightKg: 60);
  const pull8 = SetData(reps: 8);

  if (profile == SampleProfile.supersetHistory) {
    // Mon 23 Nov: an ordinary session; Thu 3 Dec, 19:40: the superset.
    final old = await sets(bench, at(11, 23, 18, 12), [
      for (final reps in [8, 8, 6, 6, 6]) SetData(reps: reps, weightKg: 60),
    ]);
    await entries.finishDraft(old.entry.id);
    final b = await sets(bench, at(12, 3, 19, 40), [bench8, bench8, bench8]);
    final p = await sets(pullUp, at(12, 3, 19, 41), [pull8, pull8, pull8]);
    now(at(12, 3, 19, 44));
    await entries.finishSupersetDrafts([b.entry.id, p.entry.id]);
    return;
  }

  // The "last" lines of the run (board 165): a session each on 9 Oct.
  Future<void> last(Exercise e, SetData set) async {
    final d = await sets(e, at(10, 9, 18, 0), [set, set]);
    await entries.finishDraft(d.entry.id);
  }

  await last(bench, bench8);
  await last(pullUp, pull8);
  if (profile == SampleProfile.supersetTimed) {
    final plank = await make('Plank', 'Abs', type: ExerciseType.timed);
    await last(plank, const SetData.timed(durationSeconds: 50));
    final core = await routines.create(
      name: 'Core day',
      exerciseIds: [pullUp.id, plank.id],
      linkedNext: {pullUp.id},
    );
    final start = zone.fromWallClock(sampleNow);
    await runs.start(core.id, at: start);
    await sets(pullUp, start, [pull8]);
    clock.set(sampleNow);
    return;
  }
  final press = await make('Overhead Press', 'Shoulders');
  final raise = await make('Lateral Raise', 'Shoulders');
  await last(press, const SetData(reps: 8, weightKg: 40));
  await last(raise, const SetData(reps: 12, weightKg: 10));
  final upper = [bench.id, pullUp.id, press.id, raise.id];

  if (profile == SampleProfile.supersetFour) {
    final squat = await make('Back Squat', 'Legs');
    final treadmill = await exercises.create(
      name: 'Treadmill',
      type: ExerciseType.cardio,
      cardioFields: const [CardioFieldSpec.preset(CardioPreset.distance)],
    );
    await routines.create(
      name: 'Full body',
      exerciseIds: [...upper, squat.id, treadmill.id],
      linkedNext: {bench.id, pullUp.id, press.id},
    );
    clock.set(sampleNow);
    return;
  }
  final routine = await routines.create(
    name: 'Upper day',
    exerciseIds: upper,
    linkedNext: profile == SampleProfile.supersetEditNone ? {} : {bench.id},
  );
  if (profile == SampleProfile.supersetRun ||
      profile == SampleProfile.supersetRest) {
    final start = zone.fromWallClock(sampleNow);
    await runs.start(routine.id, at: start);
    await sets(bench, start, [bench8]);
    if (profile == SampleProfile.supersetRest) {
      await sets(pullUp, start, [pull8]);
    }
  }
  clock.set(sampleNow);
}

/// The interval profiles (appendix 5, screens 155 to 163).
Future<void> _seedIntervals(AppDatabase db, SampleProfile profile) async {
  const zone = BerlinZone();
  ZonedInstant at(int month, int day, int h, int m) =>
      zone.fromWallClock(DateTime(2026, month, day, h, m));
  final clock = SettableClock(intervalsNow);
  void now(ZonedInstant z) =>
      clock.set(DateTime.fromMillisecondsSinceEpoch(z.utcMillis));
  final exercises = DriftExerciseRepository(db, clock);
  final entries = DriftEntryRepository(db, clock);
  final fields = DriftCardioFieldRepository(db);
  final stairs = await exercises.create(
    name: 'Stairmaster',
    type: ExerciseType.cardio,
    cardioFields: const [
      CardioFieldSpec.preset(CardioPreset.level),
      CardioFieldSpec.preset(CardioPreset.calories),
      CardioFieldSpec.custom(
        name: 'Floors',
        unit: 'floors',
        step: 1,
        scope: CardioScope.session,
      ),
    ],
  );
  final f = {
    for (final x in await fields.fields(stairs.id))
      x.preset?.name ?? x.name!: x.id,
  };
  final level = f['level']!;
  final kcal = f['calories']!;
  final floors = f['Floors']!;
  Future<EntryDetail> save(ZonedInstant when, CardioData data) {
    now(when);
    return entries.saveCardioDraft(
      exerciseId: stairs.id,
      data: data,
      performedAt: when,
    );
  }

  CardioInterval iv(int minutes, double lvl) =>
      CardioInterval(durationSeconds: minutes * 60, values: {level: lvl});

  // The WARN-7 reference: 13, 13, 12 minutes, then the old 25:00 session.
  for (final (m, d, minutes, lvl) in const [
    (9, 21, 13, 8.0),
    (9, 28, 12, 8.0),
    (10, 1, 13, 9.0),
  ]) {
    final e = await save(
      at(m, d, 18, 5),
      CardioData.ofIntervals(
        [iv(minutes, lvl)],
        values: {kcal: 140, floors: 36},
      ),
    );
    await entries.finishDraft(e.entry.id);
  }
  final old = await save(
    at(10, 11, 18, 5),
    CardioData(
      durationSeconds: 1500,
      values: {level: 8, kcal: 280, floors: 52},
    ),
  );
  await entries.finishDraft(old.entry.id);

  final today = at(12, 3, 19, 40);
  final example = [iv(1, 6), iv(2, 8), iv(10, 10)];
  switch (profile) {
    case SampleProfile.intervalsEmpty:
      await save(today, CardioData(durationSeconds: 60, values: {level: 6}));
    case SampleProfile.intervalsOne:
      await save(today, CardioData.ofIntervals([iv(1, 6)]));
    case SampleProfile.intervalsThree:
      await save(today, CardioData.ofIntervals(example));
    case SampleProfile.intervalsLong:
      await save(
        today,
        CardioData.ofIntervals([iv(1, 6), iv(2, 8), iv(100, 10)]),
      );
    default:
      final e = await save(
        today,
        CardioData.ofIntervals(example, values: {kcal: 142, floors: 38}),
      );
      now(at(12, 3, 19, 55));
      await entries.finishDraft(e.entry.id);
  }
}

/// [SampleProfile.homeLateSave]: the N58 data through the real
/// repositories, so the run link is stored as the app stores it.
Future<void> _seedHomeLateSave(AppDatabase db) async {
  const zone = BerlinZone();
  ZonedInstant at(int h, int m) =>
      zone.fromWallClock(DateTime(2026, 10, 11, h, m));
  final clock = SettableClock(sampleNow);
  void now(ZonedInstant z) =>
      clock.set(DateTime.fromMillisecondsSinceEpoch(z.utcMillis));
  final exercises = DriftExerciseRepository(db, clock);
  final entries = DriftEntryRepository(db, clock);
  final runs = DriftRunRepository(db);
  // Sets as (reps, kg); four per exercise, 24 in all.
  const strength = [
    ('Biceps Cable Curl', 14, 8, 12, 25.0),
    ('Low Row', 14, 18, 10, 55.0),
    ('Scott Curler', 14, 28, 10, 20.0),
    ('Pectoral Fly Deltoid', 14, 38, 12, 40.0),
    ('Lat Pulldown', 14, 48, 10, 60.0),
    ('Kettlebell Halo', 14, 58, 12, 12.0),
  ];
  final ids = <String, String>{};
  for (final (name, _, _, _, _) in strength) {
    ids[name] = (await exercises.create(
      name: name,
      weightUnit: WeightUnit.kg,
    )).id;
  }
  final walk = await exercises.create(
    name: 'Incline walking',
    type: ExerciseType.cardio,
    cardioFields: const [
      CardioFieldSpec.preset(CardioPreset.speed),
      CardioFieldSpec.preset(CardioPreset.incline),
    ],
  );
  final pull = await DriftRoutineRepository(db, clock).create(
    name: 'Pull',
    exerciseIds: [for (final (n, _, _, _, _) in strength) ids[n]!, walk.id],
  );
  await runs.start(pull.id, at: at(14, 0));
  for (final (name, h, m, reps, kg) in strength) {
    now(at(h, m));
    late EntryDetail d;
    for (var i = 0; i < 4; i++) {
      d = await entries.addDraftSet(
        exerciseId: ids[name]!,
        set: SetData(reps: reps, weightKg: kg),
        performedAt: at(h, m),
      );
    }
    now(at(h, m + 9));
    await entries.finishDraft(d.entry.id);
  }
  // Incline walking: 20:00, 4.8 km/h, 15 %, first written and saved at
  // 19:28 while the run was still going.
  final fields = await DriftCardioFieldRepository(db).fields(walk.id);
  now(at(19, 28));
  final d = await entries.saveCardioDraft(
    exerciseId: walk.id,
    data: CardioData(
      durationSeconds: 1200,
      values: {
        for (final f in fields) f.id: f.preset == CardioPreset.speed ? 4.8 : 15,
      },
    ),
    performedAt: at(19, 28),
  );
  await entries.finishDraft(d.entry.id);
  await runs.finish(at: at(19, 30));
}

/// [SampleProfile.timed]: the timed exercise boards (appendix 3).
Future<void> _seedTimed(AppDatabase db) async {
  const zone = BerlinZone();
  ZonedInstant at(int day, [int h = 17, int m = 0]) =>
      zone.fromWallClock(DateTime(2026, 10, day, h, m));
  final clock = SettableClock(sampleNow);
  final exercises = DriftExerciseRepository(db, clock);
  final entries = DriftEntryRepository(db, clock);
  final categories = DriftCategoryRepository(db, clock);
  final ids = {
    for (final n in ['Chest', 'Back', 'Shoulders', 'Legs', 'Abs'])
      n: (await categories.create(n)).id,
  };

  Future<void> session(
    String exerciseId,
    ZonedInstant when,
    List<SetData> sets, {
    bool finish = true,
  }) async {
    clock.set(DateTime.fromMillisecondsSinceEpoch(when.utcMillis));
    late EntryDetail d;
    for (final set in sets) {
      d = await entries.addDraftSet(
        exerciseId: exerciseId,
        set: set,
        performedAt: when,
      );
    }
    if (finish) await entries.finishDraft(d.entry.id);
  }

  SetData hold(int s, [double? kg]) =>
      SetData.timed(durationSeconds: s, weightKg: kg);

  final today = zone.fromWallClock(
    sampleNow.subtract(const Duration(minutes: 20)),
  );
  final plank = await exercises.create(
    name: 'Plank',
    type: ExerciseType.timed,
    categoryId: ids['Abs'],
    timeGoalSeconds: 60,
  );
  await session(plank.id, at(7), [hold(40), hold(45), hold(35)]);
  await session(plank.id, at(9), [hold(50), hold(55), hold(45)]);
  await session(plank.id, today, [hold(45), hold(50), hold(40)], finish: false);

  final weighted = await exercises.create(
    name: 'Weighted Plank',
    type: ExerciseType.timed,
    useWeight: true,
    categoryId: ids['Abs'],
    weightUnit: WeightUnit.kg,
    timeGoalSeconds: 60,
  );
  await session(weighted.id, today, [
    hold(45, 10),
    hold(40, 10),
    hold(30, 12.5),
  ], finish: false);

  final hang = await exercises.create(
    name: 'Dead Hang',
    type: ExerciseType.timed,
    categoryId: ids['Back'],
    timeGoalSeconds: 0,
  );
  await session(hang.id, today, [hold(45), hold(50), hold(40)], finish: false);

  final bench = await exercises.create(
    name: 'Bench Press',
    categoryId: ids['Chest'],
  );
  final pushUp = await exercises.create(
    name: 'Push-Up',
    type: ExerciseType.repsOnly,
    categoryId: ids['Chest'],
  );
  for (final (i, day) in [5, 7, 9].indexed) {
    await session(bench.id, at(day, 18), [
      for (final reps in [8, 8, 6])
        SetData(reps: reps, weightKg: 60.0 + i * 2.5),
    ]);
    await session(pushUp.id, at(day, 18, 30), [
      SetData(reps: 12 + i),
      SetData(reps: 10 + i),
    ]);
  }
}

/// [SampleProfile.unusual]: the warning boards' history (appendix 2).
Future<void> _seedUnusual(AppDatabase db) async {
  const zone = BerlinZone();
  ZonedInstant at(int day, [int h = 17, int m = 0]) =>
      zone.fromWallClock(DateTime(2026, 10, day, h, m));
  final clock = SettableClock(sampleNow);
  final exercises = DriftExerciseRepository(db, clock);
  final entries = DriftEntryRepository(db, clock);
  final categories = DriftCategoryRepository(db, clock);
  final chest = await categories.create('Chest');

  /// A finished session of [exerciseId] on [when] with [sets].
  Future<void> session(
    String exerciseId,
    ZonedInstant when,
    List<SetData> sets,
  ) async {
    clock.set(DateTime.fromMillisecondsSinceEpoch(when.utcMillis));
    late EntryDetail d;
    for (final set in sets) {
      d = await entries.addDraftSet(
        exerciseId: exerciseId,
        set: set,
        performedAt: when,
      );
    }
    await entries.finishDraft(d.entry.id);
  }

  final bench = await exercises.create(
    name: 'Bench Press',
    categoryId: chest.id,
    weightUnit: WeightUnit.kg,
  );
  // Oldest first; the newest (9 Oct) is the Edit session board's.
  const heaviest = [60.0, 62.5, 60.0, 57.5];
  for (var i = 0; i < heaviest.length; i++) {
    await session(bench.id, at(1 + 2 * i), [
      for (final reps in [8, 8, 6]) SetData(reps: reps, weightKg: heaviest[i]),
    ]);
  }
  await session(bench.id, at(9, 11, 56), [
    for (final reps in [8, 8, 6, 6]) SetData(reps: reps, weightKg: 60),
  ]);

  final pushUp = await exercises.create(
    name: 'Push-Up',
    type: ExerciseType.repsOnly,
    categoryId: chest.id,
  );
  const best = [12, 14, 12, 10, 12];
  for (var i = 0; i < best.length; i++) {
    await session(pushUp.id, at(1 + 2 * i, 18), [
      SetData(reps: best[i]),
      SetData(reps: best[i] - 2),
    ]);
  }

  // Today's drafts (boards 114 to 116: THIS SESSION with 3 sets).
  clock.set(sampleNow.subtract(const Duration(minutes: 20)));
  final today = zone.fromWallClock(
    sampleNow.subtract(const Duration(minutes: 20)),
  );
  for (final reps in [8, 8, 6]) {
    await entries.addDraftSet(
      exerciseId: bench.id,
      set: SetData(reps: reps, weightKg: 60),
      performedAt: today,
    );
  }
  for (final reps in [12, 12, 10]) {
    await entries.addDraftSet(
      exerciseId: pushUp.id,
      set: SetData(reps: reps),
      performedAt: today,
    );
  }

  final tread = await exercises.create(
    name: 'Treadmill',
    type: ExerciseType.cardio,
    cardioFields: const [
      CardioFieldSpec.preset(CardioPreset.distance),
      CardioFieldSpec.preset(CardioPreset.speed),
      CardioFieldSpec.preset(CardioPreset.incline),
    ],
  );
  final fields = await DriftCardioFieldRepository(db).fields(tread.id);
  const minutes = [30, 28, 32, 30, 31];
  for (var i = 0; i < minutes.length; i++) {
    final when = at(2 + 2 * i, 7);
    clock.set(DateTime.fromMillisecondsSinceEpoch(when.utcMillis));
    final d = await entries.saveCardioDraft(
      exerciseId: tread.id,
      data: CardioData(
        durationSeconds: minutes[i] * 60,
        values: {
          for (final f in fields)
            f.id: switch (f.preset) {
              CardioPreset.distance => 5000,
              CardioPreset.speed => 10,
              _ => 1,
            },
        },
      ),
      performedAt: when,
    );
    await entries.finishDraft(d.entry.id);
  }

  final body = DriftBodyMeasurementRepository(db);
  const weights = [72.0, 72.3, 71.8, 72.5, 72.0];
  for (var i = 0; i < weights.length; i++) {
    await body.add(
      BodyMeasurementInput(
        measuredAt: at(3 + 2 * i, 7, 30),
        weightKg: weights[i],
        bodyFatPercent: 11,
      ),
    );
  }
}

/// The per-install keys of each profile (appendices 4 and 5).
Future<void> _seedTutorial(AppDatabase db, SampleProfile profile) async {
  if (profile == SampleProfile.firstRun) return;
  const zone = BerlinZone();
  int at(int month, int day) =>
      zone.fromWallClock(DateTime(2026, month, day, 17)).utcMillis;
  final install = DriftInstallStateRepository(db);
  await install.prepare(
    freshDatabase: false,
    // 14 days before the clock, which also makes `hintBackup` due (BKP-2).
    nowMillis: at(9, 28),
    region: RegionDefaults.of(null),
  );
  final unseen = switch (profile) {
    SampleProfile.hintFirstSet => Hint.values.toSet(),
    SampleProfile.hintDate => Hint.values.toSet()..remove(Hint.firstSet),
    SampleProfile.hintUnfinished => {Hint.unfinished},
    SampleProfile.hintSwipe => {Hint.swipe},
    SampleProfile.hintStreak => {Hint.streak},
    _ => const <Hint>{},
  };
  for (final h in Hint.values) {
    if (!unseen.contains(h)) await install.markHintSeen(h);
  }
  switch (profile) {
    case SampleProfile.empty ||
        SampleProfile.hintBackup ||
        SampleProfile.neverExported:
      break;
    case SampleProfile.hintBackupOld:
      await install.setLastExportAt(at(7, 6));
    default:
      await install.setLastExportAt(at(9, 21));
  }
  final today = LocalDate.fromDateTime(sampleNow);
  final (rewarded, on) = switch (profile) {
    SampleProfile.supportTwo => (2, today),
    SampleProfile.supportCapped => (3, today),
    SampleProfile.supportYesterday => (3, today.addDays(-1)),
    _ => (0, today),
  };
  for (var i = 0; i < rewarded; i++) {
    await install.recordRewardedCompletion(on);
  }
}

class _Seeder {
  _Seeder(this.db)
    : clock = SettableClock(sampleNow),
      zone = const BerlinZone() {
    categories = DriftCategoryRepository(db, clock);
    exercises = DriftExerciseRepository(db, clock);
    entries = DriftEntryRepository(db, clock);
    body = DriftBodyMeasurementRepository(db);
    routines = DriftRoutineRepository(db, clock);
    runs = DriftRunRepository(db);
  }

  final AppDatabase db;
  final SettableClock clock;
  final BerlinZone zone;
  late final DriftCategoryRepository categories;
  late final DriftExerciseRepository exercises;
  late final DriftEntryRepository entries;
  late final DriftBodyMeasurementRepository body;
  late final DriftRoutineRepository routines;
  late final DriftRunRepository runs;

  final _ids = <String, String>{};

  static double lb(num v) =>
      UnitConverter.displayToKg(v.toDouble(), WeightUnit.lb);

  /// Sets as `[reps, lb]` pairs.
  static List<SetData> sets(List<List<num>> raw) => [
    for (final s in raw) SetData(reps: s[0].toInt(), weightKg: lb(s[1])),
  ];

  static List<SetData> repeat(int n, int reps, num pounds) =>
      List.filled(n, SetData(reps: reps, weightKg: lb(pounds)));

  ZonedInstant _at(int y, int m, int d, int h, int min) =>
      zone.fromWallClock(DateTime(y, m, d, h, min));

  Future<void> _entry(
    String exercise,
    ZonedInstant at,
    List<SetData> setList, {
    bool finish = true,
  }) async {
    clock.set(DateTime.fromMillisecondsSinceEpoch(at.utcMillis));
    String? entryId;
    for (final s in setList) {
      final d = await entries.addDraftSet(
        exerciseId: _ids[exercise]!,
        set: s,
        performedAt: at,
      );
      entryId = d.entry.id;
    }
    if (finish) await entries.finishDraft(entryId!);
  }

  /// Sprint 3 appendix (screens 45, 29): Stairmaster (Level, Calories,
  /// custom Floors) with five sessions, Treadmill (Speed, Incline) with
  /// one, Rowing machine (Distance) never logged. No categories.
  Future<void> _cardio() async {
    final fields = DriftCardioFieldRepository(db);
    final stairs = await exercises.create(
      name: 'Stairmaster',
      type: ExerciseType.cardio,
      cardioFields: const [
        CardioFieldSpec.preset(CardioPreset.level),
        CardioFieldSpec.preset(CardioPreset.calories),
        CardioFieldSpec.custom(name: 'Floors', unit: 'floors', step: 1),
      ],
    );
    final tread = await exercises.create(
      name: 'Treadmill',
      type: ExerciseType.cardio,
      cardioFields: const [
        CardioFieldSpec.preset(CardioPreset.speed),
        CardioFieldSpec.preset(CardioPreset.incline),
      ],
    );
    await exercises.create(
      name: 'Rowing machine',
      type: ExerciseType.cardio,
      cardioFields: const [CardioFieldSpec.preset(CardioPreset.distance)],
    );
    final s = {
      for (final f in await fields.fields(stairs.id))
        f.preset?.name ?? f.name!: f.id,
    };
    final t = {
      for (final f in await fields.fields(tread.id)) f.preset!.name: f.id,
    };
    Future<void> session(
      Exercise x,
      ZonedInstant at,
      int minutes,
      Map<String, double> values,
    ) async {
      clock.set(DateTime.fromMillisecondsSinceEpoch(at.utcMillis));
      final d = await entries.saveCardioDraft(
        exerciseId: x.id,
        data: CardioData(durationSeconds: minutes * 60, values: values),
        performedAt: at,
      );
      await entries.finishDraft(d.entry.id);
    }

    for (final (m, d, h, min, dur, level, kcal, floors) in const [
      (9, 21, 7, 40, 25, 5.0, 230.0, 42.0),
      (9, 28, 7, 40, 30, 5.0, 260.0, 50.0),
      (10, 2, 7, 40, 30, 6.0, 280.0, 55.0),
      (10, 7, 7, 40, 30, 5.0, 260.0, 48.0),
      (10, 11, 18, 5, 25, 8.0, 280.0, 52.0),
    ]) {
      await session(stairs, _at(2026, m, d, h, min), dur, {
        s['level']!: level,
        s['calories']!: kcal,
        s['Floors']!: floors,
      });
    }
    await session(tread, _at(2026, 10, 3, 7, 30), 40, {
      t['speed']!: 8.5,
      t['incline']!: 2,
    });
  }

  /// Today's three entries (Home's "Today", wireframe 1).
  Future<void> _today() async {
    await _entry(
      'Ab Machine',
      _at(2026, 10, 12, 9, 56),
      sets([
        [12, 115],
        [12, 115],
        [12, 115],
        [12, 125],
        [12, 125],
        [12, 125],
      ]),
    );
    await _entry(
      'Kettlebell Halo',
      _at(2026, 10, 12, 10, 12),
      repeat(4, 8, 18),
    );
    await _entry(
      'Landmine 180',
      _at(2026, 10, 12, 10, 22),
      sets([
        [6, 0],
        [6, 0],
        [8, 0],
        [8, 0],
        [8, 11],
      ]),
    );
  }

  /// Sprint 7 appendix 1, dated five weeks earlier (Q75).
  Future<void> _records({required bool finishLast}) async {
    final bench = _ids['Bench Press']!;
    await exercises.setWeightUnit(bench, WeightUnit.kg);
    List<SetData> kg(List<List<num>> raw) => [
      for (final s in raw)
        SetData(reps: s[0].toInt(), weightKg: s[1].toDouble()),
    ];
    await _entry(
      'Bench Press',
      _at(2026, 9, 15, 18, 5),
      kg([
        [8, 60],
        [8, 60],
        [7, 60],
        [7, 57.5],
      ]),
    );
    final record = kg([
      [8, 62.5],
      [8, 62.5],
      [6, 62.5],
      [6, 60],
    ]);
    if (finishLast) {
      await _entry('Bench Press', _at(2026, 9, 29, 17, 41), record);
      await _entry(
        'Kettlebell Halo',
        _at(2026, 10, 5, 18, 0),
        repeat(4, 8, 15),
      );
    } else {
      await _entry(
        'Bench Press',
        _at(2026, 10, 12, 16, 30),
        record,
        finish: false,
      );
    }
  }

  /// Sprint 7 appendix 1 for the Records screen (106) and the details
  /// sheet (109), 23 days earlier (Q75).
  Future<void> _recordsList() async {
    List<SetData> kg(List<List<num>> raw) => [
      for (final s in raw)
        SetData(reps: s[0].toInt(), weightKg: s[1].toDouble()),
    ];
    List<SetData> reps(List<int> raw) => [
      for (final r in raw) SetData(reps: r, weightKg: null),
    ];
    for (final n in ['Bench Press', 'Squat', 'Leg Press']) {
      await exercises.setWeightUnit(_ids[n]!, WeightUnit.kg);
    }
    for (final (name, cat, type) in const [
      ('Pull-Up', 'Back', ExerciseType.repsOnly),
      ('Triceps Press', 'Triceps', ExerciseType.repsWeight),
      ('Pectoral Fly Rear', 'Chest', ExerciseType.repsWeight),
    ]) {
      _ids[name] = (await exercises.create(
        name: name,
        type: type,
        categoryId: _ids[cat],
        weightUnit: type == ExerciseType.repsWeight ? WeightUnit.kg : null,
      )).id;
    }
    await _entry(
      'Bench Press',
      _at(2026, 9, 27, 18, 5),
      kg([
        [8, 60],
        [8, 60],
        [7, 60],
        [7, 57.5],
      ]),
    );
    await _entry(
      'Bench Press',
      _at(2026, 10, 11, 17, 41),
      kg([
        [8, 62.5],
        [8, 62.5],
        [6, 62.5],
        [6, 60],
      ]),
    );
    await _entry(
      'Squat',
      _at(2026, 9, 22, 18, 0),
      kg([
        [5, 95],
        [5, 95],
        [5, 95],
      ]),
    );
    await _entry(
      'Squat',
      _at(2026, 10, 6, 18, 0),
      kg([
        [5, 100],
        [5, 100],
        [5, 95],
      ]),
    );
    await _entry('Pull-Up', _at(2026, 9, 14, 18, 0), reps([10, 9, 8]));
    await _entry('Pull-Up', _at(2026, 9, 28, 18, 0), reps([12, 10, 9]));
    await _entry(
      'Triceps Press',
      _at(2026, 9, 12, 11, 0),
      kg([
        [12, 55],
        [12, 55],
      ]),
    );
    await _entry(
      'Triceps Press',
      _at(2026, 9, 26, 11, 0),
      kg([
        [12, 59],
        [12, 59],
      ]),
    );
    await _entry(
      'Pectoral Fly Rear',
      _at(2026, 8, 29, 11, 0),
      kg([
        [12, 40],
        [12, 40],
      ]),
    );
    await _entry(
      'Pectoral Fly Rear',
      _at(2026, 9, 12, 11, 30),
      kg([
        [12, 45],
        [12, 45],
      ]),
    );
    await _entry(
      'Leg Press',
      _at(2026, 10, 1, 18, 0),
      kg([
        [10, 100],
      ]),
    );
    await _entry(
      'Leg Press',
      _at(2026, 10, 8, 18, 0),
      kg([
        [10, 110],
      ]),
    );
    await exercises.setHidden(_ids['Leg Press']!, hidden: true);
  }

  Future<void> run(SampleProfile profile) async {
    const catalogue = {
      'Abs': ['Ab Machine', 'Landmine 180', 'Crunch', 'Plank'],
      'Back': [
        'Batwing Row',
        'Lat Pulldown',
        'Seated Row',
        'Face Pull',
        'Deadlift',
        'Pull-up',
      ],
      'Biceps': ['Biceps Cable Curl', 'Hammer Curl', 'Preacher Curl'],
      'Chest': [
        'Bench Press',
        'Incline Press',
        'Cable Fly',
        'Pec Deck',
        'Dips',
      ],
      'Legs': ['Squat', 'Leg Press', 'Leg Curl', 'Calf Raise'],
      'Shoulders': ['Kettlebell Halo', 'Shoulder Press', 'Lateral Raise'],
      'Triceps': ['Rope Pushdown', 'Skull Crusher'],
      'Forearm': ['Wrist Curl', 'Reverse Curl'],
    };
    for (final MapEntry(key: cat, value: names) in catalogue.entries) {
      final c = await categories.create(cat);
      _ids[cat] = c.id;
      for (final n in names) {
        // `recordsList` has its own Reps only "Pull-Up" (same name key).
        if (profile == SampleProfile.recordsList && n == 'Pull-up') continue;
        _ids[n] = (await exercises.create(name: n, categoryId: c.id)).id;
      }
    }
    // Sprint 2 appendix (WIREFRAME_SAMPLE_DATA): Bench Press has its own
    // rest time, 02:00; its weight unit follows Settings.
    await exercises.setRestSeconds(_ids['Bench Press']!, 120);
    _ids['Decline Pushup'] = (await exercises.create(
      name: 'Decline Pushup',
      categoryId: _ids['Chest'],
    )).id;
    _ids['Triceps Arm Extension'] = (await exercises.create(
      name: 'Triceps Arm Extension',
      categoryId: _ids['Triceps'],
    )).id;

    if (profile == SampleProfile.recordsList) {
      await _recordsList();
      return;
    }

    // `streak`: this week is still open (no workout yet).
    final streak = profile == SampleProfile.streak;
    // `streakPerfectOpen`: no workout this week either.
    final noToday = streak || profile == SampleProfile.streakPerfectOpen;

    // Today: 3 exercises, 15 sets, 140 reps, 9,304 lb.
    if (!noToday) await _today();

    // Bench Press history.
    await _entry(
      'Bench Press',
      _at(2025, 11, 21, 11, 56),
      sets([
        [8, 88],
        [8, 88],
        [6, 88],
        [6, 88],
        [6, 88],
      ]),
    );
    await _entry(
      'Bench Press',
      _at(2025, 6, 30, 19, 26),
      sets([
        [10, 99],
        [10, 99],
        [8, 99],
        [8, 99],
        [10, 88],
        [10, 88],
      ]),
    );
    await _entry(
      'Bench Press',
      _at(2025, 5, 28, 15, 14),
      sets([
        [10, 99],
        [10, 99],
        [10, 99],
        [8, 99],
        [10, 88],
        [10, 88],
      ]),
    );

    // `streak`: the week of 7 Sep is a missed week.
    if (!streak) {
      await _entry(
        'Biceps Cable Curl',
        _at(2026, 9, 8, 18, 10),
        repeat(3, 10, 40),
      );
    }
    await _entry('Batwing Row', _at(2023, 10, 2, 17, 30), repeat(3, 10, 60));

    // Calendar marker days.
    for (final (m, d) in const [
      (9, 28),
      (9, 29),
      (9, 30),
      (10, 2),
      (10, 3),
      (10, 5),
      (10, 6),
      (10, 7),
      (10, 10),
      (10, 11),
    ]) {
      await _entry('Ab Machine', _at(2026, m, d, 18, 0), repeat(3, 12, 115));
    }

    // Hidden exercises with one old entry each.
    await _entry('Decline Pushup', _at(2023, 3, 14, 18, 0), repeat(3, 12, 0));
    await _entry(
      'Triceps Arm Extension',
      _at(2022, 2, 2, 18, 0),
      repeat(3, 10, 30),
    );
    await exercises.setHidden(_ids['Decline Pushup']!, hidden: true);
    await exercises.setHidden(_ids['Triceps Arm Extension']!, hidden: true);
    // Sprint 3 appendix: Forearm is no longer hidden (all 8 shown).

    await _cardio();

    if (streak) {
      // The other trained weeks of the window (27 Jul to 14 Sep), and the
      // best run: 9 weeks from 18 May to 13 Jul, then a gap (20 Jul).
      final tuesdays = [
        for (var i = 0; i < 9; i++) LocalDate(2026, 5, 19).addDays(7 * i),
        for (final (m, d) in const [(7, 28), (8, 11), (8, 18), (9, 1), (9, 15)])
          LocalDate(2026, m, d),
      ];
      for (final d in tuesdays) {
        await _entry(
          'Squat',
          _at(d.year, d.month, d.day, 18, 0),
          repeat(3, 8, 135),
        );
      }
    }

    if (profile == SampleProfile.streakPerfect ||
        profile == SampleProfile.streakPerfectOpen) {
      // The weeks of the window `base` leaves empty (27 Jul to 24 Aug,
      // 31 Aug, 14 Sep, 21 Sep); 20 Jul stays empty, so the run is 12.
      for (final (m, d) in const [
        (7, 28),
        (8, 4),
        (8, 11),
        (8, 18),
        (8, 25),
        (9, 1),
        (9, 15),
        (9, 22),
      ]) {
        await _entry('Squat', _at(2026, m, d, 18, 0), repeat(3, 8, 135));
      }
    }

    if (profile == SampleProfile.graph) {
      for (final (m, d, w) in const [
        (7, 20, 88),
        (8, 3, 99),
        (8, 24, 99),
        (9, 14, 88),
        (10, 5, 99),
      ]) {
        await _entry('Bench Press', _at(2026, m, d, 18, 0), repeat(3, 10, w));
      }
    }

    if (profile == SampleProfile.records ||
        profile == SampleProfile.recordFinish) {
      await _records(finishLast: profile == SampleProfile.records);
    }

    // Profile `routineRun`: the two Done items of the Push day run,
    // finished at 17:00 (the run's start), before the draft below.
    final runStart = _at(2026, 10, 12, 17, 0);
    if (profile == SampleProfile.routineRun) {
      await _entry('Bench Press', runStart, [
        ...repeat(2, 8, 88),
        ...repeat(3, 6, 85),
      ]);
      await _entry('Incline Press', runStart, [
        ...repeat(2, 10, 75),
        ...repeat(2, 8, 70),
      ]);
    }

    // Sprint 3 appendix: the Core day completion around today's three
    // entries (09:56 to 10:22); its routine has since been deleted.
    if (profile != SampleProfile.plainHome && !noToday) {
      await DriftRoutineCompletionRepository(db).add(
        routineId: null,
        routineName: 'Core day',
        startedAtMillis: _at(2026, 10, 12, 9, 50).utcMillis,
        finishedAt: _at(2026, 10, 12, 10, 40),
      );
    }

    // The Bench Press draft (created "yesterday", or now for `log`);
    // `routineFresh` has none, so its run offers Discard (ROUT-17).
    // Screens 65 and 68: one set, added now.
    final oneSet =
        profile == SampleProfile.hintFirstSet ||
        profile == SampleProfile.hintDate;
    final logLike =
        oneSet ||
        profile == SampleProfile.log ||
        profile == SampleProfile.logChanged ||
        profile == SampleProfile.routineLog;
    final draftAt = logLike
        ? _at(2026, 10, 12, 17, 0)
        : _at(2026, 10, 11, 17, 0);
    // `recordFinish` has its own Bench Press draft (`_records`).
    if (profile != SampleProfile.routineFresh &&
        profile != SampleProfile.recordFinish) {
      await _entry(
        'Bench Press',
        draftAt,
        sets([
          [8, 88],
          if (!oneSet) ...[
            [8, 88],
            [6, 88],
          ],
        ]),
        finish: false,
      );
    }
    if (profile == SampleProfile.logChanged) {
      // Screen 42: created now, but done on Sat 10 Oct at 09:00 (LOG-12).
      final draft = await entries.draftFor(_ids['Bench Press']!);
      await entries.setDraftPerformedAt(
        draft!.entry.id,
        _at(2026, 10, 10, 9, 0),
      );
    }

    // Body measurements (entered in lb).
    for (final (m, d, h, min, w, fat) in const [
      (2, 24, 19, 6, 65.5, 12.0),
      (3, 11, 12, 27, 64.2, 13.0),
      (3, 25, 16, 45, 63.5, 11.0),
    ]) {
      await body.add(
        BodyMeasurementInput(
          measuredAt: _at(2026, m, d, h, min),
          weightKg: lb(w),
          bodyFatPercent: fat,
        ),
      );
    }

    // Sprint 2 appendix: routines.
    final push = await routines.create(
      name: 'Push day',
      exerciseIds: [
        for (final n in const [
          'Bench Press',
          'Incline Press',
          'Cable Fly',
          'Rope Pushdown',
          'Skull Crusher',
        ])
          _ids[n]!,
      ],
    );
    for (final (name, list) in const [
      (
        'Pull day',
        ['Batwing Row', 'Lat Pulldown', 'Face Pull', 'Biceps Cable Curl'],
      ),
      ('Leg day', ['Squat', 'Leg Press', 'Leg Curl', 'Calf Raise']),
    ]) {
      await routines.create(
        name: name,
        exerciseIds: [for (final n in list) _ids[n]!],
      );
    }
    if (profile == SampleProfile.routineRun ||
        profile == SampleProfile.routineLog ||
        profile == SampleProfile.routineFresh) {
      final run = await runs.start(push.id, at: runStart);
      if (profile == SampleProfile.routineRun) {
        // Cable Fly skipped; Skull Crusher swapped for Dips.
        await runs.setSkipped(run.items[2].id, skipped: true);
      }
      if (profile != SampleProfile.routineLog) {
        // Wireframe 43 keeps the swap; a swap is not progress.
        await runs.swap(run.items[4].id, _ids['Dips']!);
      }
    }
  }
}
