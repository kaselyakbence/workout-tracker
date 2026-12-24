// Layout fidelity guard: positions of key elements at 390 x 844 dp, with
// the real fonts and sample data, against values computed from the
// wireframe markup (docs/wireframes/*.dc.html, CSS border-box, line height
// `normal`). Catches regressions such as inherited line heights or
// borders that stop taking space.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/app_drawer.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/repositories/drift_install_state_repository.dart';
import 'package:workoutlog/data/repositories/drift_settings_repository.dart';
import 'package:workoutlog/debug/sample_data.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';
import 'package:workoutlog/domain/settings/appearance.dart';
import 'package:workoutlog/features/exercises/category_filter.dart';
import 'package:workoutlog/features/exercises/use_weight_row.dart';
import 'package:workoutlog/features/exercises/weight_unit_picker.dart';
import 'package:workoutlog/features/history/exercise_history_tab.dart';
import 'package:workoutlog/features/home/draft_banner_card.dart';
import 'package:workoutlog/features/records/record_widgets.dart';
import 'package:workoutlog/features/tools/history_all/history_all_screen.dart';
import 'package:workoutlog/features/tools/import_export/import_export_dialog.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';
import 'package:workoutlog/shared/widgets/app_button.dart';
import 'package:workoutlog/shared/widgets/app_card.dart';
import 'package:workoutlog/shared/widgets/app_icon.dart';
import 'package:workoutlog/shared/widgets/app_switch.dart';
import 'package:workoutlog/shared/widgets/app_text_field.dart';
import 'package:workoutlog/shared/widgets/bottom_action_bar.dart';
import 'package:workoutlog/shared/widgets/dashed_button.dart';
import 'package:workoutlog/shared/widgets/date_range_chips.dart';
import 'package:workoutlog/shared/widgets/date_time_button.dart';
import 'package:workoutlog/shared/widgets/date_time_chips.dart';
import 'package:workoutlog/shared/widgets/empty_state.dart';
import 'package:workoutlog/shared/widgets/finished_entry_card.dart';
import 'package:workoutlog/shared/widgets/hint_card.dart';
import 'package:workoutlog/shared/widgets/line_chart.dart';
import 'package:workoutlog/shared/widgets/lolli_chart.dart';
import 'package:workoutlog/shared/widgets/pill_chip.dart';
import 'package:workoutlog/shared/widgets/routine_line.dart';
import 'package:workoutlog/shared/widgets/set_row.dart';
import 'package:workoutlog/shared/widgets/stat_tile.dart';
import 'package:workoutlog/shared/widgets/stepper_card.dart';
import 'package:workoutlog/shared/widgets/theme_choice.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

Future<void> _loadFonts() async {
  for (final (family, files) in [
    (
      'Manrope',
      ['Regular', 'Medium', 'SemiBold', 'Bold'].map((w) => 'Manrope-$w.ttf'),
    ),
    ('JetBrainsMono', ['JetBrainsMono-Medium.ttf']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f'));
    }
    await loader.load();
  }
}

Future<void> _open(
  WidgetTester tester,
  SampleProfile profile,
  Future<String> Function(AppDatabase db) route, {
  double heightDp = 844,
  bool adsRemoved = false,
  FakeClock? clock,
}) async {
  tester.view.physicalSize = Size(1170, heightDp * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final db = openTestDb();
  final location = (await tester.runAsync(() async {
    await seedSampleProfile(db, profile);
    if (adsRemoved) {
      await DriftInstallStateRepository(db).setAdsRemoved(true);
    }
    return route(db);
  }))!;
  await pumpApp(
    tester,
    db: db,
    clock: clock ?? FakeClock(sampleNow),
    location: location,
  );
  await settle(tester);
}

Future<String> _exercise(AppDatabase db, String name) async =>
    (await (db.select(
      db.exercises,
    )..where((x) => x.name.equals(name))).getSingle()).id;

/// The main pages' page bar under the 64 dp header (sprint 4, NAV-23):
/// their bodies start 10 dp lower than in sprint 3.
const _bar = AppSize.pageBarHeight;

/// Settings' compact Appearance card (sprint 7, THEME-13, board 100):
/// border 1 + padding 14, Theme row 21.9, 10, tiles 84.4 (2 + 6 + 44 + 6 +
/// 16.4 + 8 + 2), divider 14 + 1 + 12, Mode row 21.9, 10, switch 52 (the
/// shared `SegmentedTabs`, as in the Units card; the markup's is 54),
/// padding 14 + border 1.
const _appearance = 15 + 21.9 + 10 + 84.4 + 27 + 21.9 + 10 + 52 + 15;

/// How much further down everything below it sits than below the sprint 2
/// Mode card (139.6) the offsets were measured from.
const _themes = _appearance - 139.6;
const _reminders = 101.0;

/// Expects [finder]'s top (and optionally height) within [tol] dp.
void _at(
  WidgetTester tester,
  Finder finder, {
  required double top,
  double? height,
  double tol = 1.5,
}) {
  final r = tester.getRect(finder);
  expect(r.top, closeTo(top, tol), reason: 'top of $finder');
  if (height != null) {
    expect(r.height, closeTo(height, tol), reason: 'height of $finder');
  }
}

Future<String> _routine(AppDatabase db, String name) async => (await (db.select(
  db.routines,
)..where((x) => x.name.equals(name))).getSingle()).id;

Finder _card(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(AppCard)).first;

/// The tap target around [text] (buttons drawn without their own fill).
Finder _inkWell(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(InkWell)).first;

Finder _material(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(Material)).first;

/// The Fields to log Duration chip around [text] (a decorated Container).
Finder _durationChip(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(Container)).first;

void main() {
  setUpAll(_loadFonts);
  _cardioLayout();

  testWidgets('Settings (13)', (tester) async {
    // The no-ads look (LOOK-1): Remove ads on, no SUPPORT card.
    await _open(
      tester,
      SampleProfile.base,
      (_) async => Routes.settings,
      heightDp: 1500,
      adsRemoved: true,
    );
    final cards = find.byType(AppCard);
    _at(tester, find.text('APPEARANCE'), top: 74);
    // Sprint 7 (THEME-13, board 100): one compact card; the tiles 26.4
    // below its top (1 + 14 + 21.9 - 0.5 rounding + 10), 84.4 tall, the
    // selected tile's 2 dp ring setting the height of all of them.
    _at(tester, cards.at(0), top: 98.4, height: _appearance);
    final tiles = find.byType(ThemeTile);
    for (var i = 0; i < ThemeId.values.length; i++) {
      _at(tester, tiles.at(i), top: 98.4 + 1 + 14 + 21.9 + 10, height: 84.4);
    }
    _at(tester, find.text('UNITS'), top: 258 + _themes);
    // Sprint 2 (wireframe 13): Training gains the switch row. Sprint 3
    // (T8, CARDIO-14): the "Distance and speed" row is back in Units:
    // divider 1 + 2 × 16, title 21.9, hint 2 + 17.8 + 12, switch 52 =
    // 138.6 more, so everything below moves down by that.
    _at(tester, cards.at(1), top: 282.4 + _themes, height: 158 + 138.6);
    _at(tester, find.text('TRAINING'), top: 460.4 + 138.6 + _themes);
    _at(tester, cards.at(2), top: 484.8 + 138.6 + _themes, height: 269);
    final switchRow = find.ancestor(
      of: find.text(Strings.settingsAutoStart),
      matching: find.byType(ConstrainedBox),
    );
    _at(tester, switchRow.first, top: 554.8 + 138.6 + _themes, height: 64);
    expect(tester.getSize(find.byType(AppSwitch).first), const Size(56, 44));
    // Sprint 7 (X6, REM-2, board 110): the REMINDERS card after TRAINING,
    // 20 below it: border 2, padding 2 × 10, title 21.9, 3, a 3-line hint
    // (13/1.4, 18 per line box) = 101 (whole-dp line boxes).
    _at(tester, find.text('REMINDERS'), top: 773.8 + 138.6 + _themes);
    _at(tester, cards.at(3), top: 798.2 + 138.6 + _themes, height: _reminders);
    // Below it, measured from the card (line boxes round, S9): DATA 20
    // under the card, its card 24.4 under the label.
    double gap(Finder upper, Finder lower) =>
        tester.getTopLeft(lower).dy - tester.getBottomLeft(upper).dy;
    expect(gap(cards.at(3), find.text('DATA')), closeTo(20, 2));
    expect(
      tester.getTopLeft(cards.at(4)).dy -
          tester.getTopLeft(find.text('DATA')).dy,
      closeTo(24.4, 1.5),
    );
    // Sprint 3 (CAT-5): the Categories row joins the DATA card (60 + 1);
    // sprint 4 (PRE-11) adds Load presets: 4 rows of 60, 3 dividers.
    expect(tester.getSize(cards.at(4)).height, closeTo(245, 1.5));
  });

  // Sprint 5 (81, SUP-1): the SUPPORT card, a 60 dp row with its 1 px
  // border. Sprint 6 (Q65 a): below the Appearance cards, 20 under the
  // Mode card, UNITS 20 below it.
  testWidgets('Settings with the SUPPORT card (81)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (_) async => Routes.settings,
      heightDp: 1200,
    );
    final cards = find.byType(AppCard);
    _at(tester, find.text('APPEARANCE'), top: 74);
    _at(tester, cards.at(0), top: 98.4, height: _appearance);
    _at(tester, find.text('SUPPORT'), top: 258 + _themes);
    _at(tester, cards.at(1), top: 282.4 + _themes, height: 62);
    expect(
      tester.getTopLeft(find.text(Strings.supportDeveloper)).dy -
          tester.getTopLeft(cards.at(1)).dy,
      closeTo(1 + (60 - 21.9 - 2 - 17.8) / 2, 1.5),
    );
    _at(tester, find.text('UNITS'), top: 364.4 + _themes);
  });

  // Sprint 2 (S8): routines, from the RoutineRun/Detail/Edit markup.
  testWidgets('Routines (31)', (tester) async {
    await _open(tester, SampleProfile.routineRun, (_) async => Routes.routines);
    // 64 header + 10 page bar + 8; cards 12 apart; 52 play buttons; FAB 28 above.
    final push = tester.getRect(_card('Push day'));
    final pull = tester.getRect(_card('Pull day'));
    expect(push.top, closeTo(72 + _bar, 0.5));
    expect(pull.top - push.bottom, closeTo(12, 0.5));
    expect(
      tester.getSize(
        find.bySemanticsLabel(Strings.resumeRoutineNamed('Push day')),
      ),
      const Size(52, 52),
    );
    // Name 17/700, meta 3 below, preview 6 below the meta.
    final name = tester.getRect(find.text('Push day'));
    final meta = tester.getRect(find.text(Strings.routineInProgress(2, 5)));
    expect(name.top - push.top, closeTo(16 + 1.5, 0.5));
    expect(meta.top - name.bottom, closeTo(3, 0.5));
    _at(tester, find.byType(FloatingActionButton), top: 844 - 28 - 60);
  });

  testWidgets('Routine in progress (34)', (tester) async {
    await _open(
      tester,
      SampleProfile.routineRun,
      (_) async => Routes.routineRun,
    );
    // Progress 14/600 at 64; bars 8 below, 6 high; cards 12 below, 68 min
    // high, 10 apart.
    final progress = tester.getRect(find.text(Strings.runProgress(2, 5, 1)));
    expect(progress.top, closeTo(64, 0.5));
    final bench = tester.getRect(_card('Bench Press'));
    expect(bench.top, closeTo(progress.bottom + 8 + 6 + 12, 0.5));
    expect(bench.height, closeTo(68, 0.5));
    final incline = tester.getRect(_card('Incline Press'));
    expect(incline.top - bench.bottom, closeTo(10, 0.5));
    // NEXT UP card: 1.5 accent outline; swap and skip 44 square.
    expect(
      tester.getSize(find.bySemanticsLabel(Strings.swapNamed('Rope Pushdown'))),
      const Size(44, 44),
    );
    expect(
      tester
          .getSize(find.bySemanticsLabel(Strings.undoSkipNamed('Cable Fly')))
          .height,
      44,
    );
  });

  testWidgets('Routine in progress, nothing done (43)', (tester) async {
    await _open(
      tester,
      SampleProfile.routineFresh,
      (_) async => Routes.routineRun,
    );
    expect(find.text(Strings.finishWorkout), findsNothing);
    // Bar: 1 + 14 + button 54 + 8 + note (two 12 dp lines, 32.8) + 22
    // above the bottom edge.
    _at(tester, _material(Strings.discardWorkout), top: 727.2, height: 54);
    _at(
      tester,
      find.text(Strings.discardWorkoutNote),
      top: 789.2,
      height: 32.8,
    );
  });

  testWidgets('Routine (37)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (db) async => Routes.routine(await _routine(db, 'Pull day')),
    );
    final hint = tester.getRect(find.text(Strings.routineHint(4)));
    expect(hint.top, closeTo(64, 0.5));
    final first = tester.getRect(_card('Batwing Row'));
    expect(first.top - hint.bottom, closeTo(12, 0.5));
    expect(first.height, closeTo(68, 0.5));
    final second = tester.getRect(_card('Lat Pulldown'));
    expect(second.top - first.bottom, closeTo(10, 0.5));
    _at(tester, find.byType(FloatingActionButton), top: 844 - 28 - 60);
  });

  testWidgets('Edit routine (33)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (db) async => Routes.editRoutine(await _routine(db, 'Push day')),
    );
    // EXERCISES 20 below the field; cards 6 below it, 64 high, 30 apart
    // (board 33's 8 became board 164's 30 in sprint 8: the link sits in
    // the gap, SSET-2).
    final field = tester.getRect(find.byType(TextField));
    final label = tester.getRect(find.text('EXERCISES'));
    expect(label.top - field.bottom, closeTo(20, 0.5));
    final bench = tester.getRect(
      find
          .ancestor(
            of: find.text('Bench Press'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(bench.top - label.bottom, closeTo(6, 0.5));
    expect(bench.height, closeTo(64, 0.5));
    final incline = tester.getRect(
      find
          .ancestor(
            of: find.text('Incline Press'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(incline.top - bench.bottom, closeTo(AppSize.linkGap, 0.5));
    expect(
      tester.getSize(find.bySemanticsLabel(Strings.removeNamed('Bench Press'))),
      const Size(44, 44),
    );
  });

  testWidgets('Home with a routine in progress (36)', (tester) async {
    await _open(tester, SampleProfile.routineRun, (_) async => Routes.home);
    // 64 + 10 + 6; 12 above the draft banner.
    final card = tester.getRect(_card(Strings.routineInProgressTitle));
    expect(card.top, closeTo(70 + _bar, 0.5));
    final banner = tester.getRect(
      find
          .ancestor(
            of: find.text(Strings.draftBannerTitle('Bench Press')),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(banner.top - card.bottom, closeTo(12, 0.5));
  });

  testWidgets('Log from a routine (38)', (tester) async {
    await _open(
      tester,
      SampleProfile.routineLog,
      (db) async => Routes.exerciseInRun(await _exercise(db, 'Bench Press')),
    );
    // Sprint 5 (LOG-2): the name (26 line) over "Push day · 1 of 5" (15
    // line) 1 below it, the block centred on the back button, 8 after it.
    final name = tester.getRect(find.text('Bench Press'));
    final line = tester.getRect(
      find.text(Strings.runPosition('Push day', 1, 5)),
    );
    expect(name.height, 26);
    expect(line.height, 15);
    expect(line.top - name.bottom, closeTo(1, 0.5));
    final back = tester.getRect(find.bySemanticsLabel(Strings.backToRoutine));
    expect((name.top + line.bottom) / 2, closeTo(back.center.dy, 0.5));
    expect(name.left - back.right, closeTo(8, 0.5));
    final block = tester.getRect(
      find.bySemanticsLabel(Strings.runTitleLabel('Push day', 1, 5)),
    );
    expect(block.height, greaterThanOrEqualTo(44));
    // No strip: the timer row starts the bottom bar (1 + 12 above it).
    final bar = tester.getRect(find.byType(BottomActionBar));
    final timer = tester.getRect(find.bySemanticsLabel(Strings.resetRestTimer));
    expect(timer.top - bar.top, closeTo(1 + 12, 0.5));
  });

  // Sprint 5 (FIX-36): search and the filter pill share one row, 4 under
  // the page bar and 6 + 6 above the first card.
  Finder pill(String label) => find.ancestor(
    of: find.text(label),
    matching: find.byType(CategoryFilterPill),
  );

  testWidgets('Exercises (3)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.exercises);
    final search = tester.getRect(find.byType(SearchField));
    expect(search.top, closeTo(68 + _bar, 0.5));
    expect(search.height, 48);
    expect(search.left, 20);
    // The pill: 44 high, centred on the row, at the right end, 10 apart.
    _at(tester, pill(Strings.categoryFilterAll), top: 70 + _bar, height: 44);
    final box = tester.getRect(pill(Strings.categoryFilterAll));
    expect(box.right, 370);
    expect(box.left - search.right, closeTo(10, 0.5));
    // Natural width (inline-flex): 1 + 12, the 16 dp mark, 8, the text.
    expect(
      tester.getRect(find.text(Strings.categoryFilterAll)).left - box.left,
      closeTo(37, 0.5),
    );
    _at(tester, find.byType(AppCard).at(0), top: 128 + _bar, height: 72);
    _at(tester, find.byType(AppCard).at(1), top: 210 + _bar, height: 72);
    _at(tester, find.byType(FloatingActionButton), top: 756, height: 60);
  });

  testWidgets('Exercises and Cardio with running items (184, 185)', (
    tester,
  ) async {
    for (final (route, first, line, second) in [
      (Routes.exercises, 'Face Pull', Strings.inProgressSets(2), 'Bench Press'),
      (
        Routes.cardio,
        'Treadmill',
        Strings.inProgressDuration('12:30'),
        'Stairmaster',
      ),
    ]) {
      await _open(
        tester,
        SampleProfile.runningItems,
        (_) async => route,
        clock: FakeClock(runningNow),
      );
      // 72 high like the others, the 1.5 outline inside; 10 apart; the
      // line 3 under the name.
      final card = tester.getRect(_card(first));
      expect(card.height, closeTo(72, 0.5));
      expect(tester.getRect(_card(second)).top - card.bottom, closeTo(10, 0.5));
      final name = tester.getRect(find.text(first));
      final text = tester.getRect(find.text(line));
      expect(name.left - card.left, closeTo(16 + 1.5, 0.1));
      expect(text.top - name.bottom, closeTo(3, 0.5));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
  });

  testWidgets('Category filter sheet (49) and Exercises filtered (48)', (
    tester,
  ) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.exercises);
    await tester.tap(pill(Strings.categoryFilterAll));
    await tester.pumpAndSettle();
    final sheet = tester.getRect(find.byType(AppBottomSheet));
    Finder inSheet(String text) => find.descendant(
      of: find.byType(AppBottomSheet),
      matching: find.text(text),
    );
    Rect row(String name) => tester.getRect(
      find.ancestor(of: inSheet(name), matching: find.byType(Container)).first,
    );
    final title = tester.getRect(find.text(Strings.categoryFilterTitle));
    // Border 1, padding 14, handle 4, 16 under it; 8 under the title.
    expect(title.top - sheet.top, closeTo(35, 0.5));
    final all = row(Strings.allExercises);
    expect(all.top - title.bottom, closeTo(8, 0.5));
    expect(all.height, closeTo(55, 0.5));
    expect(row('Abs').top, closeTo(all.bottom, 0.5));
    expect(row('Triceps').top - all.top, closeTo(8 * 55, 0.5));
    expect(sheet.bottom - row('Triceps').bottom, closeTo(24, 0.5));
    expect(find.text('29'), findsOneWidget);
    // Radio 24 at the row's left, the name 14 to its right.
    expect(tester.getRect(inSheet('Abs')).left - all.left, closeTo(38, 0.5));

    await tester.tap(inSheet('Chest'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomSheet), findsNothing);
    _at(tester, pill('Chest'), top: 70 + _bar, height: 44);
    expect(tester.getRect(pill('Chest')).right, 370);
    expect(
      [
        for (final e in tester.widgetList<Text>(
          find.descendant(
            of: find.byType(AppCard),
            matching: find.byWidgetPredicate(
              (w) => w is Text && w.style?.fontSize == 16,
            ),
          ),
        ))
          e.data,
      ],
      ['Bench Press', 'Cable Fly', 'Dips', 'Incline Press', 'Pec Deck'],
    );
  });

  testWidgets('Drawer (2)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.exercises);
    await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AppDrawer)).width, 304);
    _at(tester, _material(Strings.navHome), top: 96, height: 52);
    // Padding 16 inside the 1 px right border (border-box): 304 - 17.
    expect(tester.getRect(_material(Strings.navHome)).right, 287);
    // Sprint 3: Categories is gone (CAT-1); Cardio sits between Exercises
    // and Routines (CARDIO-1), each item 52 + 4 apart.
    // (The Exercises page behind also says "Exercises": look in the drawer.)
    _at(
      tester,
      find
          .ancestor(
            of: find.descendant(
              of: find.byType(AppDrawer),
              matching: find.text(Strings.navExercises),
            ),
            matching: find.byType(Material),
          )
          .first,
      top: 152,
      height: 52,
    );
    _at(tester, _material(Strings.navCardio), top: 208, height: 52);
    _at(tester, _material(Strings.navRoutines), top: 264, height: 52);
    _at(tester, _material(Strings.navTools), top: 320, height: 52);
    expect(find.text('Categories'), findsNothing);
    // Sprint 6 (boards 85, 86, RM-6): Remove ads (60 dp), 8 dp, the line,
    // 12 dp, Settings (52 dp) last, 24 above the bottom.
    _at(tester, _material(Strings.removeAds), top: 687, height: 60);
    _at(tester, _material(Strings.navSettings), top: 768, height: 52);
  });

  testWidgets('Settings: Categories (52)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (_) async => Routes.settingsCategories,
    );
    final intro = tester.getRect(find.text(Strings.categoriesIntro));
    expect(intro.top, closeTo(64, 0.5));
    final card = tester.getRect(find.byType(AppCard));
    expect(card.top - intro.bottom, closeTo(14, 0.5));
    expect(card.left, 20);
    expect(card.width, 350);
    // 8 rows: 64, then 64 + a hairline each; 2 for the card border.
    expect(card.height, closeTo(8 * 64 + 7 + 2, 0.5));
    expect(find.byType(AppSwitch), findsNWidgets(8));
    expect(tester.getSize(find.byType(AppSwitch).first), const Size(56, 44));
    expect(find.text('6 exercises'), findsOneWidget); // Back
  });

  testWidgets('Hidden items (28)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.settingsHidden);
    Finder row(String name) => find
        .ancestor(of: find.text(name), matching: find.byType(Container))
        .last;
    // Sprint 3 (CAT-5): exercises only; the intro grows to three lines.
    final intro = tester.getRect(find.text(Strings.hiddenIntro));
    expect(intro.top, closeTo(64, 0.5));
    final label = tester.getRect(find.text('EXERCISES'));
    // The intro's 4 dp margin collapses into the label's 20 (CSS).
    expect(label.top - intro.bottom, closeTo(20, 0.5));
    expect(tester.getRect(row('Decline Pushup')).height, closeTo(72, 0.5));
    expect(find.text('CATEGORIES'), findsNothing);
  });

  testWidgets('Log (7)', (tester) async {
    await _open(
      tester,
      SampleProfile.log,
      (db) async => Routes.exercise(await _exercise(db, 'Bench Press')),
    );
    // Sprint 3 (LOG-1', N15): no date/time chips; the cards start the
    // content, and Add set shares its row with the 54 x 54 date/time button.
    expect(find.byType(DateTimeChips), findsNothing);
    _at(tester, find.byType(StepperCard).first, top: 132, height: 172.5);
    _at(tester, _material(Strings.addSet), top: 316.5, height: 54);
    final button = tester.getRect(find.byType(DateTimeButton));
    expect(button.left, closeTo(316, 0.5));
    expect(button.size, const Size(54, 54));
    expect(tester.getRect(_material(Strings.addSet)).right, closeTo(306, 0.5));
    expect(find.byKey(const ValueKey('dateTimeChangedDot')), findsNothing);
    // Sprint 5 (LOG-1): THIS SESSION is a 44 dp row 4 below Add set, the
    // set count 10 after the label, the note button at the end (margin
    // -8); the sets follow at once, and no notes field is left.
    final note = tester.getRect(find.bySemanticsLabel(Strings.addNote));
    expect(note.size, const Size(44, 44));
    expect(note.top, closeTo(316.5 + 54 + 4, 0.5));
    expect(note.right, closeTo(378, 0.5));
    final count = tester.getRect(find.text(Strings.setCount(3)));
    final label = tester.getRect(find.text('THIS SESSION'));
    expect(count.left - label.right, closeTo(10, 0.5));
    expect(find.byKey(const ValueKey('noteDot')), findsNothing);
    _at(tester, find.byType(SetRow).first, top: 418.5, height: 44);
    expect(find.byType(TextField), findsNothing);
    _at(tester, _material(Strings.finishExercise), top: 770, height: 54);
    // The kg | lb switch (UNIT-13): 44 x 44 targets, the lb pill centred
    // where the markup has it (x 343, 23 below the card's top edge).
    final lb = tester.getRect(find.bySemanticsLabel(Strings.useLb));
    expect(lb.size, const Size(44, 44));
    expect(lb.center.dx, closeTo(343, 0.5));
    expect(lb.center.dy, closeTo(132 + 1 + 22, 0.5));
    expect(find.text(Strings.fieldWeightPlain), findsOneWidget);
  });

  testWidgets('Log, date changed (42) and the Date and time modal (41, 72)', (
    tester,
  ) async {
    await _open(
      tester,
      SampleProfile.logChanged,
      (db) async => Routes.exercise(await _exercise(db, 'Bench Press')),
    );
    final dot = tester.getRect(
      find.byKey(const ValueKey('dateTimeChangedDot')),
    );
    // Markup: 9 x 9, right 9 and top 9 inside the 1 dp border.
    expect(dot.size, const Size(9, 9));
    expect(dot.right, closeTo(370 - 10, 0.5));
    expect(dot.top, closeTo(316.5 + 10, 0.5));
    expect(find.text('THIS SESSION · 10/10 09:00'), findsOneWidget);

    await tester.tap(find.byType(DateTimeButton));
    await tester.pumpAndSettle();
    final dialog = tester.getRect(
      find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first,
    );
    expect(dialog.left, 20);
    expect(dialog.width, 350);
    _at(
      tester,
      find.text(Strings.dateTimeNote),
      top: dialog.top + 21 + 27.3 + 4,
    );
    final date = tester.getRect(
      find.bySemanticsLabel(Strings.dateChip('10/10/2026')),
    );
    final time = tester.getRect(
      find.bySemanticsLabel(Strings.timeChip('09:00')),
    );
    expect(date.height, 56);
    expect(time.size, const Size(124, 56));
    expect(time.right, closeTo(349, 0.5));
    expect(time.left - date.right, closeTo(10, 0.5));
    // The draft has sets: "Reset to start" (72, DT-2).
    final reset = tester.getRect(find.text(Strings.resetToStart));
    expect(reset.center.dx, closeTo(195, 0.5));
    _at(
      tester,
      _material(Strings.done),
      top: date.bottom + 10 + 44 + 14,
      height: 52,
    );
    expect(dialog.bottom - tester.getRect(_material(Strings.done)).bottom, 21);
  });

  testWidgets('Edit exercise (26)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (db) async => Routes.editExercise(await _exercise(db, 'Bench Press')),
    );
    _at(tester, find.byType(TextField), top: 94.4, height: 52);
    // Text 15 dp inside the field (padding 14 + border 1).
    expect(tester.getRect(find.byType(EditableText)).left, closeTo(35, 0.5));
    // Sprint 2 (wireframe 26): Weight unit and Rest time between Type and
    // Category; section labels 18 above (content-box: 44 + 2 × 4 + 2 × 1).
    // Checked relative to their neighbours: every 12-px text line renders
    // 16.0 dp against CSS's 16.39, a drift inherited from sprint 1 that
    // adds up down this screen (DECISIONS, S5; for the S9 audit).
    Rect at(Finder f) => tester.getRect(f);
    final unitLabel = at(find.text(Strings.fieldWeightUnit));
    // Sprint 8 (board 147): Count locked, then Weight with Use weight.
    final countNote = at(find.text(Strings.countLockedHint));
    final weightLabel = at(find.text(Strings.fieldWeightPlain));
    final useWeight = at(find.byType(UseWeightRow));
    final typeNote = at(find.text(Strings.useWeightOnHint));
    final picker = at(find.byType(WeightUnitPicker));
    final unitNote = at(find.text(Strings.editExerciseUnitHint));
    final restLabel = at(find.text(Strings.fieldRestTime));
    final restCard = at(
      find
          .ancestor(
            of: find.text(Strings.restThisExercise), // the sample's 02:00
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      at(find.byType(LockedCountField)).height,
      closeTo(AppSize.inputHeight, 0.5),
    );
    expect(weightLabel.top - countNote.bottom, closeTo(18, 0.5));
    expect(useWeight.top - weightLabel.bottom, closeTo(6, 0.5));
    expect(useWeight.height, closeTo(56, 0.5));
    expect(typeNote.top - useWeight.bottom, closeTo(6, 0.5));
    expect(unitLabel.top - typeNote.bottom, closeTo(18, 0.5));
    expect(picker.top - unitLabel.bottom, closeTo(6, 0.5));
    expect(picker.height, closeTo(54, 0.5));
    expect(unitNote.top - picker.bottom, closeTo(6, 0.5));
    expect(restLabel.top - unitNote.bottom, closeTo(18, 0.5));
    expect(restCard.top - restLabel.bottom, closeTo(6, 0.5));
    expect(restCard.height, closeTo(124, 0.5));
    // Since sprint 8 the Category section is below the fold: scroll to it
    // and measure it against the rest card there.
    await tester.ensureVisible(
      find.text(Strings.fieldCategoryOptional, skipOffstage: false),
    );
    await tester.pumpAndSettle();
    final restCardNow = at(
      find
          .ancestor(
            of: find.text(Strings.restThisExercise),
            matching: find.byType(Container),
          )
          .first,
    );
    final category = at(find.text(Strings.fieldCategoryOptional));
    final rename = at(_inkWell(Strings.rename));
    // Sprint 3 (wireframe 26): the label row is the 44-high Rename target,
    // 14 below; the label is centred in it; chips overlap it by 2.
    expect(rename.top - restCardNow.bottom, closeTo(14, 0.5));
    expect(rename.height, closeTo(44, 0.5));
    expect(rename.right, closeTo(378, 0.5));
    expect(category.center.dy, closeTo(rename.center.dy, 0.5));
    final none = at(_material(Strings.none));
    expect(none.top - rename.bottom, closeTo(-2, 0.5));
    expect(find.text('02:00'), findsOneWidget);
    expect(find.text(Strings.useDefaultRestTime), findsOneWidget);
    expect(find.byType(BottomActionBar), findsOneWidget);
  });

  testWidgets('New category (50) and Rename category (51) dialogs', (
    tester,
  ) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.exercises);
    await tester.tap(find.byTooltip(Strings.newExercise));
    await tester.pumpAndSettle();
    // New exercise (4, sprint 3): the 44-high label row 4 under the unit
    // hint, chips 2 into it.
    final hint = tester.getRect(find.text(Strings.newExerciseUnitHint));
    final rename = tester.getRect(_inkWell(Strings.rename));
    expect(rename.top - hint.bottom, closeTo(4, 0.5));
    expect(
      tester.getRect(_material(Strings.none)).top - rename.bottom,
      closeTo(-2, 0.5),
    );
    // "+ New" is 44 like the other chips (CLN-2).
    expect(tester.getSize(_material(Strings.newChip)).height, closeTo(44, 0.5));
    await tester.tap(find.text(Strings.newChip));
    await tester.pumpAndSettle();
    Rect dialog() => tester.getRect(
      find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first,
    );
    expect(dialog().left, 20);
    expect(dialog().width, 350);
    var title = tester.getRect(find.text(Strings.newCategory));
    // Border 1 + padding 20; the Name label 16 under the title.
    expect(title.top - dialog().top, closeTo(21, 0.5));
    final field = tester.getRect(find.byType(TextField).last);
    expect(field.height, closeTo(52, 0.5));
    expect(find.text(Strings.categoryNamePlaceholder), findsOneWidget);
    expect(
      tester
              .getRect(
                find
                    .ancestor(
                      of: find.descendant(
                        of: find.byType(Dialog),
                        matching: find.text(Strings.save),
                      ),
                      matching: find.byType(Material),
                    )
                    .first,
              )
              .top -
          field.bottom,
      closeTo(18, 0.5),
    );
    await tester.tap(find.text(Strings.cancel).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.rename));
    await tester.pumpAndSettle();
    await tester.tap(
      find.bySemanticsLabel(Strings.renameCategoryLabel('Chest')),
    );
    await tester.pumpAndSettle();
    title = tester.getRect(find.text(Strings.renameCategory));
    final message = tester.getRect(find.text(Strings.categoryUsage(5)));
    expect(message.top - title.bottom, closeTo(4, 0.5));
    expect(
      tester.getRect(find.text(Strings.fieldName).last).top - message.bottom,
      closeTo(16, 0.5),
    );
  });

  testWidgets('Empty state (16)', (tester) async {
    await _open(tester, SampleProfile.empty, (_) async => Routes.exercises);
    // Sprint 4 (PRE-11): Load presets, 12 below, makes the centred block
    // 68 taller, so it starts 34 higher than in sprint 1.
    _at(tester, find.text(Strings.exercisesEmptyTitle), top: 358.5 + _bar / 2);
    _at(
      tester,
      _material(Strings.addExercise),
      top: 465.5 + _bar / 2,
      height: 56,
    );
    _at(
      tester,
      _material(Strings.loadPresets),
      top: 465.5 + 56 + 12 + _bar / 2,
      height: 56,
    );
  });

  // ---- Phase 4 ----

  Future<void> tab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await settle(tester);
  }

  testWidgets('History (8)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (db) async => Routes.exercise(await _exercise(db, 'Bench Press')),
    );
    await tab(tester, Strings.tabHistory);
    final cards = find.byType(HistoryEntryCard);
    // Sprint 7 (PR-6, board 105): the Records strip comes first, 14 below
    // the tabs (border 1 + padding 12, label 16.4, 4, mono 16 21.1, 2,
    // date 15, padding 12 + border 1); the cards follow 12 below it.
    _at(tester, find.byType(RecordsStrip), top: 132, height: 84.5);
    const s = 84.5 + 12;
    // 5 sets of 33 (min-height 32 + hairline).
    _at(tester, cards.at(0), top: 132 + s, height: 245.8);
    _at(tester, cards.at(1), top: 389.8 + s);
    _at(tester, find.text('Fri, 21 Nov 2025'), top: 147 + s + (28 - 21.9) / 2);
  });

  testWidgets('Graph (9)', (tester) async {
    await _open(
      tester,
      SampleProfile.graph,
      (db) async => Routes.exercise(await _exercise(db, 'Bench Press')),
    );
    await tab(tester, Strings.tabGraph);
    _at(tester, _material('Max weight'), top: 132, height: 44);
    _at(tester, find.byType(DateChip).first, top: 188, height: 44);
    _at(tester, find.byType(LolliChart), top: 248, height: 280);
    _at(tester, find.byType(StatTile).first, top: 540, height: 79.4);
  });

  testWidgets('Edit session (25)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (db) async => Routes.exercise(await _exercise(db, 'Bench Press')),
    );
    await tab(tester, Strings.tabHistory);
    await tester.tap(find.bySemanticsLabel(Strings.editSession).first);
    await settle(tester);
    _at(tester, find.text('Bench Press'), top: 64);
    _at(tester, find.byType(DateTimeChips), top: 100.6, height: 44);
    _at(tester, find.text(Strings.columnReps), top: 162.6);
    _at(tester, find.byKey(const ValueKey(0)), top: 185, height: 61);
    _at(tester, find.byType(DashedButton), top: 500, height: 52);
    _at(tester, find.byType(BottomActionBar), top: 691, height: 153);
  });

  testWidgets('History empty (19)', (tester) async {
    await _open(
      tester,
      SampleProfile.logEmpty,
      (db) async =>
          Routes.exercise(await _exercise(db, 'Incline Dumbbell Press')),
    );
    await tab(tester, Strings.tabHistory);
    // Centred in 118..844 above a 60 dp bottom padding.
    _at(tester, find.text(Strings.historyEmptyTitle), top: 429.5);
    _at(tester, _material(Strings.logASet), top: 536.5, height: 56);
  });

  // ---- Phase 5 ----

  testWidgets('Home (1)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.home);
    _at(tester, find.byType(DraftBannerCard), top: 70 + _bar, height: 63);
    _at(tester, find.text(Strings.youLastWorkedOut), top: 151 + _bar);
    _at(tester, find.text('Today'), top: 171.4 + _bar, height: 46.4);
    final tile = find.ancestor(
      of: find.text('15'),
      matching: find.byType(Container),
    );
    _at(tester, tile.first, top: 231.8 + _bar, height: 71.4);
    // Board 176: the line's 44 dp row, 10 below the tiles and 4 above the
    // cards, replaces "DETAILS" (HOME-13, HOME-17).
    expect(find.text(Strings.details), findsNothing);
    _at(tester, find.byType(RoutineLine), top: 325.6 + _bar, height: 19.1);
    expect(tester.getRect(find.byType(RoutineLine)).left, 22);
    _at(
      tester,
      find.byType(FinishedEntryCard).first,
      top: 361.2 + _bar,
      height: 218.2,
    );
    // Wireframe 1 (sprint 2): no floating "+" button (HOME-6 removed, N1);
    // the shared + is faded out and inert on Home (NAV-24).
    expect(find.byType(FloatingActionButton).hitTestable(), findsNothing);
  });

  // ---- Sprint 4, U9: hints (66, 67, 69, 70, 65, 68) ----

  testWidgets('Home swipe hint (66)', (tester) async {
    await _open(tester, SampleProfile.hintSwipe, (_) async => Routes.home);
    // margin 6 0 12 0 under the content's 6 dp padding; 350 wide.
    final card = tester.getRect(find.byType(HintCard));
    expect(card.top, closeTo(76 + _bar, 0.5));
    expect(card.left, 20);
    expect(card.width, 350);
    // Two title lines and three body lines: 12 + 95.8 + 12 + 2 (borders).
    expect(card.height, closeTo(121.8, 1.5));
    _at(tester, find.byType(DraftBannerCard), top: card.bottom + 12);
  });

  testWidgets('Home streak hint (67)', (tester) async {
    await _open(tester, SampleProfile.hintStreak, (_) async => Routes.home);
    // Absolute: top 84, right 20, 268 wide (over the content).
    final card = tester.getRect(find.byType(HintCard));
    expect(card.top, closeTo(84, 0.5));
    expect(card.right, 370);
    expect(card.width, 268);
    _at(tester, find.byType(DraftBannerCard), top: 70 + _bar, height: 63);
  });

  testWidgets('Home unfinished hint (69)', (tester) async {
    await _open(tester, SampleProfile.hintUnfinished, (_) async => Routes.home);
    // 18 under the banner (the margins collapse), 14 above the label.
    final card = tester.getRect(find.byType(HintCard));
    expect(card.top, closeTo(70 + _bar + 63 + 18, 1.5));
    _at(tester, find.text(Strings.youLastWorkedOut), top: card.bottom + 14);
  });

  testWidgets('Home backup hint (70)', (tester) async {
    await _open(tester, SampleProfile.hintBackup, (_) async => Routes.home);
    final card = tester.getRect(find.byType(HintCard));
    expect(card.top, closeTo(76 + _bar, 0.5));
    // 44 dp targets for the link and Got it.
    expect(
      tester.getSize(find.bySemanticsLabel(Strings.openImportExport)).height,
      44,
    );
    expect(
      tester.getSize(find.bySemanticsLabel(Strings.a11yDismissHint)).height,
      44,
    );
  });

  Future<String> bench(AppDatabase db) async {
    final row = await (db.select(
      db.exercises,
    )..where((x) => x.name.equals('Bench Press'))).getSingle();
    return Routes.exercise(row.id);
  }

  testWidgets('Log first-set hint (65)', (tester) async {
    await _open(tester, SampleProfile.hintFirstSet, bench);
    final row = tester.getRect(find.byType(DateTimeButton));
    final card = tester.getRect(find.byType(HintCard));
    expect(card.top, closeTo(row.bottom + 14, 0.5));
    expect(card.width, 350);
  });

  testWidgets('Log date hint (68)', (tester) async {
    await _open(tester, SampleProfile.hintDate, bench);
    final row = tester.getRect(find.byType(DateTimeButton));
    final card = tester.getRect(find.byType(HintCard));
    expect(card.top, closeTo(row.bottom + 12, 0.5));
  });

  testWidgets('Home with no routine (53)', (tester) async {
    await _open(tester, SampleProfile.plainHome, (_) async => Routes.home);
    expect(find.byType(RoutineLine), findsNothing);
    _at(tester, find.text(Strings.details), top: 325.3 + _bar);
    _at(
      tester,
      find.byType(FinishedEntryCard).first,
      top: 351.7 + _bar,
      height: 218.2,
    );
  });

  testWidgets('Home first run (15)', (tester) async {
    await _open(tester, SampleProfile.empty, (_) async => Routes.home);
    _at(
      tester,
      find.text(Strings.homeEmptyTitle),
      top: 180 + _bar,
      height: 34.5,
    );
    _at(
      tester,
      _material(Strings.addFirstExercise),
      top: 293.5 + _bar,
      height: 56,
    );
    _at(tester, _material(Strings.importBackup), top: 359.5 + _bar, height: 52);
    _at(tester, find.text(Strings.howItWorks), top: 443.5 + _bar);
    final card = find.ancestor(
      of: find.text(Strings.howItWorksSteps.first.title),
      matching: find.byType(Container),
    );
    _at(tester, card.last, top: 469.9 + _bar, height: 192);
  });

  testWidgets('Unfinished sheet (14)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.home);
    await tester.tap(find.byType(DraftBannerCard));
    await tester.pumpAndSettle();
    _at(tester, find.byType(AppBottomSheet), top: 844 - 507.5, height: 507.5);
  });

  // ---- Phase 6 ----

  testWidgets('Tools (6)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.tools);
    Finder tile(String title) =>
        find.ancestor(of: find.text(title), matching: find.byType(Material));
    // Sprint 7 (PR-10, board 108): Calendar | Weight, Statistics |
    // Records, History | Import / Export.
    Rect at(String subtitle) => tester.getRect(tile(subtitle).first);
    _at(tester, tile('Workout days').first, top: 72 + _bar, height: 150);
    expect(at('Workout days').left, 20);
    expect(at('Body stats').top, closeTo(72 + _bar, 1.5));
    expect(at('Body stats').left, greaterThan(195));
    _at(tester, tile('Totals and trends').first, top: 234 + _bar, height: 150);
    expect(at('Totals and trends').left, 20);
    expect(at('Personal bests').top, closeTo(234 + _bar, 1.5));
    expect(at('Personal bests').height, closeTo(150, 1.5));
    expect(at('Personal bests').left, greaterThan(195));
    expect(at('All exercises').top, closeTo(396 + _bar, 1.5));
    expect(at('All exercises').left, 20);
    expect(at('Last exported 3 weeks ago').top, closeTo(396 + _bar, 1.5));
    expect(at('Last exported 3 weeks ago').left, greaterThan(195));
  });

  testWidgets('Statistics (39)', (tester) async {
    await _open(
      tester,
      SampleProfile.stats,
      (_) async => Routes.toolsStatistics,
    );
    // A detail title: 22/700 like Calendar and History (all).
    final title = tester.renderObject<RenderParagraph>(
      find.text(Strings.titleStatistics),
    );
    expect(title.text.style!.fontSize, 22);
    _at(tester, _material(Strings.statsRanges.first), top: 64, height: 44);
  });

  testWidgets('History (all) (11)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.toolsHistory);
    _at(tester, find.byType(DateRangeChips), top: 64, height: 44);
    final cards = find.byType(HistoryAllCard);
    _at(tester, cards.at(0), top: 122, height: 242.8);
    _at(tester, cards.at(1), top: 376.8);
  });

  testWidgets('Calendar (10)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.toolsCalendar);
    _at(tester, _material('Oct 2026'), top: 64, height: 44);
    _at(tester, find.text('Mo'), top: 124);
    _at(
      tester,
      find.bySemanticsLabel(RegExp(r'^Mon, 28 Sept 2026')),
      top: 146.4,
      height: 56,
    );
    _at(tester, find.text(Strings.calendarLegend), top: 458.4, tol: 2);
    final card = find.ancestor(
      of: find.text('3 exercises · 15 sets'),
      matching: find.byType(Material),
    );
    // Board 175: the date as a heading, 14 below the legend, then the card
    // 8 below it with 14 dp of padding.
    _at(tester, find.text('Mon, 12 Oct 2026'), top: 490.2, height: 21.9);
    _at(tester, card.first, top: 520.1, height: 89.4);
    _at(tester, find.byType(RoutineLine), top: 535.1, height: 17.8);
  });

  testWidgets('Weight cards (187, 188, 192)', (tester) async {
    await _open(
      tester,
      SampleProfile.weightCards,
      (_) async => Routes.toolsWeight,
    );
    Finder card(String label) =>
        find.ancestor(of: find.text(label), matching: find.byType(StepperCard));
    void across(Finder f, double left, double width) {
      expect(tester.getTopLeft(f).dx, closeTo(left, 0.1));
      expect(tester.getSize(f).width, closeTo(width, 0.1));
    }

    _at(tester, card('Weight (kg)'), top: 188, height: 187.2);
    across(card('Weight (kg)'), 20, 169);
    across(card('Body fat (%)'), 201, 169);
    _at(tester, card('Waist (cm)'), top: 387.2, height: 187.2);
    // The line: 6 under the value's box less its padding, 10 to the buttons.
    _at(tester, find.text('Last 20.8'), top: 286.2, tol: 2);
    final remove = find.bySemanticsLabel(Strings.removeMeasurement('Waist'));
    expect(tester.getSize(remove), const Size(44, 44));
    final cardBox = tester.getRect(card('Waist (cm)'));
    expect(cardBox.right - tester.getRect(remove).right, 3);
    expect(tester.getRect(remove).top - cardBox.top, 1);

    // Board 187: without Waist, Weight has the full row and no line.
    await tester.tap(remove);
    await tester.pump();
    _at(tester, card('Weight (kg)'), top: 188, height: 167.2);
    across(card('Weight (kg)'), 20, 350);
    _at(tester, card('Muscle mass (%)'), top: 367.2, height: 187.2);
    _at(tester, find.text(Strings.addMeasurement), top: 574.4, tol: 2);

    // Board 192: only Weight.
    for (final name in ['Body fat', 'Muscle mass']) {
      await tester.tap(find.bySemanticsLabel(Strings.removeMeasurement(name)));
      await tester.pump();
    }
    _at(tester, find.text(Strings.addMeasurement), top: 375.2);
    // The note's outline, 14 under the two lines of chips.
    final note = tester.getRect(find.byType(InputDecorator));
    expect(note.height, closeTo(48, 1));
    _at(tester, find.byType(InputDecorator), top: 509.6, tol: 2);
  });

  testWidgets('Weight cards: the buttons of a row stay level when a value '
      'or a label is drawn smaller', (tester) async {
    await _open(tester, SampleProfile.weightCards, (db) async {
      await DriftSettingsRepository(db).setWeightUnit(WeightUnit.lb);
      return Routes.toolsWeight;
    });
    tester.view.physicalSize = const Size(360 * 3, 1500 * 3);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    double top(String label) =>
        tester.getTopLeft(find.bySemanticsLabel(label)).dy;
    // "168.xx" and "Muscle mass (%)" are too wide for half of 360 dp.
    expect(top(Strings.decreaseWeight), top(Strings.decreaseField('Body fat')));
    expect(
      top(Strings.decreaseField('Muscle mass')),
      top(Strings.decreaseField('Waist')),
    );
  });

  testWidgets('Weight (12)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.toolsWeight);
    _at(tester, find.byType(DateTimeChips), top: 132, height: 44);
    // Sprint 9 (board 188): two cards; the "Last" line of Body fat adds 20
    // to both.
    _at(tester, find.byType(StepperCard).first, top: 188, height: 187.2);
    _at(tester, find.byType(StepperCard).last, top: 188, height: 187.2);
    _at(tester, find.text(Strings.addMeasurement), top: 395.2);
    _at(tester, _material(Strings.saveEntry), top: 766, height: 54);
    await tester.tap(find.text(Strings.tabHistory));
    await tester.pump();
    final card = find.ancestor(
      of: find.text('Wed, 25 Mar 2026'),
      matching: find.byType(Material),
    );
    _at(tester, card.first, top: 132, height: 136.9);
    await tester.tap(find.text(Strings.tabGraph));
    await tester.pump();
    // Sprint 9 (board 190): the line graph, measured below.
    _at(tester, find.widgetWithText(PillChip, 'Weight'), top: 132, height: 44);
  });

  testWidgets('Weight line graph (190, 191)', (tester) async {
    await _open(
      tester,
      SampleProfile.weightGraph,
      (_) async => Routes.toolsWeight,
      clock: FakeClock(weightNow),
    );
    await tester.tap(find.text(Strings.tabGraph));
    await tester.pumpAndSettle();
    for (final range in ['3M', '1Y']) {
      await tester.tap(find.text(range));
      await tester.pumpAndSettle();
      final chip = find.widgetWithText(PillChip, 'Weight');
      _at(tester, chip, top: 132, height: 44);
      expect(tester.getSize(chip).width, closeTo(80.4, 1));
      // Card 188 to 547: 1 + 6, the ranges 44, 14, the chart, the legend.
      final option = find.bySemanticsLabel(
        range == '3M' ? '3 months' : '1 year',
      );
      _at(tester, option, top: 195, height: 44);
      expect(tester.getSize(option).width, closeTo(60, 0.1));
      final chart = find.byType(LineChart);
      _at(tester, chart, top: 253, height: 250);
      expect(tester.getTopLeft(chart).dx, 37);
      expect(tester.getSize(chart).width, 316);
      _at(tester, find.byType(StatTile).first, top: 560, height: 72.8, tol: 1);
      expect(tester.getSize(find.byType(StatTile).first).width, 169);
    }
    // The label of a tapped point: 28 high, 4 over the chart.
    await tester.tap(find.text('3M'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(37 + 38 + 264 * 52 / 91, 400));
    await tester.pumpAndSettle();
    final label = tester.getRect(
      find
          .ancestor(
            of: find.textContaining('Sat, 14 Nov', findRichText: true),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(label.top, 249);
    expect(label.height, closeTo(28, 0.5));
    expect(label.width, closeTo(144, 3));
    expect(label.center.dx, closeTo(37 + 188.9, 0.6));
  });

  // ---- Phase 7 ----

  Finder dialogBox(String text) =>
      find.ancestor(of: find.text(text), matching: find.byType(Material)).first;

  testWidgets('Import / Export idle (24)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.tools);
    await tester.tap(find.text('Last exported 3 weeks ago'));
    await tester.pumpAndSettle();
    final box = tester.getRect(dialogBox(Strings.exportLabel));
    // Centred (Phase 2 decision); everything else relative to its top.
    // Sprint 4 (BKP-7): the "Last exported" row (12 dp margin, 44 dp) and
    // 10 dp before Export backup add 54 dp.
    expect(box.height, closeTo(441.8, 1.5));
    expect(box.top, closeTo((844 - 441.8) / 2, 1.5));
    _at(tester, find.text(Strings.importExport).last, top: box.top + 21);
    final row = find
        .ancestor(
          of: find.text(Strings.lastExported),
          matching: find.byType(Container),
        )
        .first;
    _at(tester, row, top: box.top + 143.4, height: 44);
    expect(tester.getRect(row).left, closeTo(box.left + 21, 0.5));
    _at(
      tester,
      _material(Strings.exportBackup),
      top: box.top + 197.4,
      height: 52,
    );
    _at(
      tester,
      _material(Strings.chooseFile),
      top: box.top + 368.8,
      height: 52,
    );
  });

  testWidgets('Import / Export preview (24)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.tools);
    final plan = ImportPlanner.plan(
      BackupCodec.decode(
        File('test/fixtures/backup_v1.json').readAsStringSync(),
      ),
      const ExistingData(),
    );
    unawaited(
      showDialog<void>(
        context: tester.element(find.byType(Scaffold).first),
        builder: (_) => ImportExportDialog(initialPlan: plan),
      ),
    );
    await tester.pumpAndSettle();
    final box = tester.getRect(dialogBox(Strings.previewIntro));
    expect(box.height, closeTo(468.8, 1.5));
    _at(tester, find.text(Strings.previewIntro), top: box.top + 65.1);
    _at(tester, _material(Strings.import), top: box.top + 395.8, height: 52);
  });
}

/// Sprint 3, phase T8: the Cardio area against the markup (wireframes 29,
/// 30, 45, 47). Values in dp at 390 wide.
void _cardioLayout() {
  testWidgets('Cardio list (45)', (tester) async {
    await _open(tester, SampleProfile.base, (_) async => Routes.cardio);
    // Header 64, page bar 10, the search line (4 + 48 + 6, FIX-35), list
    // padding 6; cards min-height 72, 10 apart, 20 in.
    final search = tester.getRect(find.byType(SearchField));
    expect(search, const Rect.fromLTWH(20, 68 + _bar, 350, 48));
    expect(find.text(Strings.searchCardio), findsOneWidget);
    final first = tester.getRect(_card('Stairmaster'));
    expect(first.top, closeTo(128 + _bar, 0.5));
    expect(first.height, closeTo(72, 0.5));
    expect(first.left, 20);
    expect(first.width, 350);
    expect(
      tester.getRect(_card('Treadmill')).top,
      closeTo(128 + _bar + 72 + 10, 0.5),
    );
    // Padding 0 16 inside the 1 px border.
    expect(tester.getRect(find.text('Stairmaster')).left, 20 + 16 + 1);
    expect(tester.getRect(find.text('25:00')).right, closeTo(370 - 17, 0.5));
    // Meta 3 below the name; caption 3 below the duration.
    expect(
      tester.getRect(find.text('Yesterday')).top -
          tester.getRect(find.text('Stairmaster')).bottom,
      closeTo(3, 0.5),
    );
    expect(
      tester.getRect(find.text('last session').first).top -
          tester.getRect(find.text('25:00')).bottom,
      closeTo(3, 0.5),
    );
    // FAB 60 × 60, 20 from the right, 28 above the bottom.
    final fab = tester.getRect(find.byType(FloatingActionButton));
    expect(fab.size, const Size(60, 60));
    expect(fab.right, 370);
    expect(fab.bottom, closeTo(844 - 28, 0.5));
  });

  testWidgets('Cardio activity, Log (155)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (db) async => Routes.cardioActivity(await _exercise(db, 'Stairmaster')),
    );
    // Since Y6 (board 155): Duration and the per-interval fields (Level,
    // Floors) as stepper cards in two columns of 169, 12 apart, under the
    // 64 header and the tabs; content padding 14. Calories is whole
    // session (INT-6): not a card.
    final cards = find.byType(StepperCard);
    expect(cards, findsNWidgets(3));
    final duration = tester.getRect(cards.at(0));
    final level = tester.getRect(cards.at(1));
    final floors = tester.getRect(cards.at(2));
    expect(duration.top, closeTo(64 + 54 + 14, 1));
    expect(duration.left, 20);
    expect(duration.width, closeTo(169, 0.5));
    expect(level.top, duration.top);
    expect(level.left - duration.right, closeTo(12, 0.5));
    expect(floors.top - duration.bottom, closeTo(12, 0.5));
    expect(floors.left, 20);
    // Add interval 54 high, 12 below the cards; the date/time button
    // 54 x 54, 10 apart, at the right.
    final add = tester.getRect(
      find.widgetWithText(AppButton, Strings.addInterval),
    );
    final dt = tester.getRect(find.byType(DateTimeButton));
    expect(add.top - floors.bottom, closeTo(12, 0.5));
    expect(add.height, closeTo(54, 0.5));
    expect(add.left, 20);
    expect(dt.size, const Size(54, 54));
    expect(dt.right, 370);
    expect(dt.left - add.right, closeTo(10, 0.5));
    // THIS SESSION: a 44 row 4 below, the note button overlapping the
    // padding by 8; the empty text 18 below the row.
    final note = tester.getRect(find.bySemanticsLabel(Strings.addNote));
    expect(note.top - add.bottom, closeTo(4, 0.5));
    expect(note.height, closeTo(44, 0.5));
    expect(note.right, closeTo(378, 0.5));
    final empty = tester.getRect(find.text(Strings.noIntervalsBody));
    expect(empty.top - note.bottom, closeTo(18, 1.5));
    expect(empty.left, closeTo(24, 0.5));
    // Bottom bar: padding 12/20 (+ border); Finish session alone, full
    // width.
    final bar = tester.getRect(find.byType(BottomActionBar));
    expect(bar.bottom, 844);
    expect(bar.height, closeTo(1 + 12 + 54 + 20, 0.5));
    final finish = tester.getRect(
      find.widgetWithText(AppButton, Strings.finishSession),
    );
    expect(finish.left, 20);
    expect(finish.width, 350);
    expect(find.byType(DateTimeButton), findsOneWidget);
  });

  testWidgets('Cardio activity, History (29)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (db) async => Routes.cardioActivity(await _exercise(db, 'Stairmaster')),
    );
    await tester.tap(find.text(Strings.tabHistory));
    await settle(tester);
    Rect row(String date) => tester.getRect(
      find.ancestor(of: find.text(date), matching: find.byType(Container)).last,
    );
    final first = row('Sun, 11 Oct 2026');
    final second = row('Wed, 7 Oct 2026');
    expect(first.top, closeTo(64 + 54 + 14, 1));
    // 1 + 14 + 28 header + 8 + 4 rows of 36 + 1 + 8 + 1.
    expect(first.height, closeTo(1 + 14 + 28 + 8 + 4 * 37 + 8 + 1, 1));
    expect(second.top - first.bottom, closeTo(12, 0.5));
    // Labels 96 wide from the inner left; values after them.
    final label = tester.getRect(find.text('Calories').first);
    final value = tester.getRect(find.text('280 kcal').first);
    expect(label.left, closeTo(20 + 17, 0.5));
    expect(value.left - label.left, closeTo(96, 0.5));
  });

  testWidgets('Custom field sheet (44)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (db) async => Routes.editCardio(await _exercise(db, 'Stairmaster')),
    );
    final pencil = find.bySemanticsLabel(Strings.editCustomField('Floors'));
    await tester.ensureVisible(pencil);
    await tester.pumpAndSettle();
    await tester.tap(pencil);
    await settle(tester);
    final sheet = tester.getRect(find.byType(AppBottomSheet));
    Rect text(String t) => tester.getRect(
      find.descendant(of: find.byType(AppBottomSheet), matching: find.text(t)),
    );
    final title = text(Strings.customFieldTitle);
    // Border 1, padding 14, handle 4 + 16; title 16 above the Name label.
    expect(title.top - sheet.top, closeTo(35, 0.5));
    final name = text(Strings.fieldName);
    expect(name.top - title.bottom, closeTo(16, 0.5));
    final fields = find.descendant(
      of: find.byType(AppBottomSheet),
      matching: find.byType(TextField),
    );
    final nameField = tester.getRect(fields.at(0));
    expect(nameField.top - name.bottom, closeTo(6, 0.5));
    expect(nameField.height, closeTo(52, 0.5));
    final unit = text(Strings.fieldUnitOptional);
    expect(unit.top - nameField.bottom, closeTo(16, 0.5));
    final unitField = tester.getRect(fields.at(1));
    expect(unitField.top - unit.bottom, closeTo(6, 0.5));
    expect(
      text(Strings.customUnitHint).top - unitField.bottom,
      closeTo(6, 0.5),
    );
    final step = text(Strings.fieldStep);
    expect(step.top - text(Strings.customUnitHint).bottom, closeTo(16, 0.5));
    // Segment: border 1 + padding 4 + 44 + 4 + 1; its hint 6 below.
    final stepHint = text(Strings.customStepHint);
    expect(stepHint.top - step.bottom, closeTo(6 + 54 + 6, 0.5));
    // Cancel and Save: 54 high, 12 apart, 22 below the hint.
    final cancel = tester.getRect(
      find.widgetWithText(AppButton, Strings.cancel).last,
    );
    final save = tester.getRect(
      find.widgetWithText(AppButton, Strings.save).last,
    );
    // How it counts (board 163, INT-6): 16 below the hint, the segment 6
    // below it, its note 6 below; Cancel and Save 16 below, 10 apart.
    final scope = text(Strings.howItCounts);
    expect(scope.top - stepHint.bottom, closeTo(16, 0.5));
    final scopeNote = text(Strings.scopeNote);
    expect(scopeNote.top - scope.bottom, closeTo(6 + 54 + 6, 0.5));
    expect(cancel.top - scopeNote.bottom, closeTo(16, 0.5));
    expect(cancel.height, closeTo(54, 0.5));
    expect(save.left - cancel.right, closeTo(10, 0.5));
    expect(cancel.width, closeTo(save.width, 0.5));
    // Divider 20 + 1 + 14, then Hide field 52; its note 8 below; padding 28.
    final hide = tester.getRect(
      find.widgetWithText(AppButton, Strings.hideField),
    );
    expect(hide.top - cancel.bottom, closeTo(35, 0.5));
    expect(hide.height, closeTo(52, 0.5));
    final note = text(Strings.hideFieldHint);
    expect(note.top - hide.bottom, closeTo(8, 0.5));
    expect(sheet.bottom - note.bottom, closeTo(28, 0.5));
    expect(hide.left, 20);
    expect(hide.right, 370);
  });

  testWidgets('Cardio empty (46) and New cardio activity (47)', (tester) async {
    await _open(tester, SampleProfile.empty, (_) async => Routes.cardio);
    // The shared empty state, centred in 74..844 above 80 dp of padding.
    final tile = tester.getRect(
      find
          .ancestor(
            of: find
                .descendant(
                  of: find.byType(EmptyState),
                  matching: find.byType(AppIcon),
                )
                .first,
            matching: find.byType(Container),
          )
          .first,
    );
    expect(tile.size, const Size(96, 96));
    final title = tester.getRect(find.text(Strings.cardioEmptyTitle));
    expect(title.top - tile.bottom, closeTo(24, 0.5));
    final button = tester.getRect(_material(Strings.addCardioActivity));
    expect(button.height, closeTo(56, 0.5));
    expect(button.left, 36);
    expect(button.right, 390 - 36);
    // Sprint 4: Load presets, 56 high, 12 below (PRE-11), ends the block.
    final presets = tester.getRect(_material(Strings.loadPresets));
    expect(presets.top - button.bottom, closeTo(12, 0.5));
    expect(presets.height, closeTo(56, 0.5));
    expect(
      (tile.top + presets.bottom) / 2,
      closeTo((64 + _bar + 844 - 80) / 2, 1),
    );

    await tester.tap(find.text(Strings.addCardioActivity));
    await settle(tester);
    final sheet = tester.getRect(find.byType(AppBottomSheet));
    Rect text(String t) => tester.getRect(
      find.descendant(of: find.byType(AppBottomSheet), matching: find.text(t)),
    );
    final heading = text(Strings.newCardioActivity);
    expect(heading.top - sheet.top, closeTo(35, 0.5));
    final field = tester.getRect(find.byType(TextField).last);
    expect(field.top - text(Strings.fieldName).bottom, closeTo(6, 0.5));
    expect(field.height, closeTo(52, 0.5));
    // "Fields to log" 18 below the field, chips 6 below it.
    final label = text(Strings.fieldsToLog);
    expect(label.top - field.bottom, closeTo(18, 0.5));
    final duration = text(Strings.fieldDuration);
    // The Duration chip is 44 high like the presets (CLN-2), its text
    // centred 22 below the chip's top.
    expect(
      tester.getRect(_durationChip(Strings.fieldDuration)).height,
      closeTo(44, 0.5),
    );
    expect(duration.center.dy - label.bottom, closeTo(6 + 22, 0.5));
    final hint = text(Strings.newCardioFieldsHint);
    final cancel = tester.getRect(
      find.widgetWithText(AppButton, Strings.cancel).last,
    );
    expect(cancel.top - hint.bottom, closeTo(24, 0.5));
    expect(cancel.height, closeTo(54, 0.5));
    expect(sheet.bottom - cancel.bottom, closeTo(28, 0.5));
  });

  testWidgets('Cardio activity, Graph (29)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (db) async => Routes.cardioActivity(await _exercise(db, 'Stairmaster')),
    );
    await tester.tap(find.text(Strings.tabGraph));
    await settle(tester);
    // Chips and dates as on the exercise graph (9), then the chart card 14
    // below with a 230 dp plot: 1 + 16 + 230 + 12 + 1 (the exercise graph:
    // 16 below, 250). Tiles 12 below.
    _at(tester, _material('Duration'), top: 132, height: 44);
    _at(tester, find.byType(DateChip).first, top: 188, height: 44);
    _at(tester, find.byType(LolliChart), top: 246, height: 260);
    _at(tester, find.byType(StatTile).first, top: 518, height: 79.4);
    // Y labels right-aligned in a 32 dp column, the plot 8 to its right.
    final card = tester.getRect(find.byType(LolliChart));
    final plot = tester.getRect(find.byType(LolliPlot));
    expect(plot.left - card.left, closeTo(1 + 12, 0.5));
    expect(plot.height, closeTo(230, 0.5));
    final tiles = find.byType(StatTile);
    expect(
      tester.getRect(tiles.at(1)).left - tester.getRect(tiles.at(0)).right,
      closeTo(12, 0.5),
    );
  });

  testWidgets('Fields to log chips (30, 47)', (tester) async {
    await _open(
      tester,
      SampleProfile.base,
      (db) async => Routes.editCardio(await _exercise(db, 'Stairmaster')),
    );
    // Preset chips 44 high, 8 apart; Duration: 14 + border, check 14, gap
    // 6. The Duration chip, custom field chips and "+ Custom field" are
    // 44 high too (CLN-2).
    // (Text rects: chip finders by ancestor also match the Wrap.)
    final durationText = tester.getRect(find.text('Duration'));
    final distanceText = tester.getRect(find.text('Distance'));
    expect(durationText.center.dy, closeTo(distanceText.center.dy, 0.5));
    expect(tester.getRect(_durationChip('Duration')).height, closeTo(44, 0.5));
    expect(tester.getRect(_material('Distance')).height, closeTo(44, 0.5));
    expect(
      tester.getRect(_durationChip('Duration')).center.dy,
      closeTo(tester.getRect(_material('Distance')).center.dy, 0.5),
    );
    // Duration's right padding 15, the gap 8, Distance's left padding 15.
    expect(distanceText.left - durationText.right, closeTo(15 + 8 + 15, 0.5));
    // Three rows of 44, 8 apart: Floors (with "+ Custom field") starts the
    // third row, 15 in from the screen padding.
    final floors = tester.getRect(find.text('Floors'));
    expect(
      floors.center.dy - durationText.center.dy,
      closeTo(22 + 8 + 44 + 8 + 22, 0.5),
    );
    expect(floors.left, closeTo(20 + 15, 0.5));
    final floorsChip = tester.getRect(_material('Floors'));
    expect(floorsChip.height, closeTo(44, 0.5));
    final addChip = tester.getRect(
      find.widgetWithText(PillChip, Strings.addCustomField),
    );
    expect(addChip.height, closeTo(44, 0.5));
    expect(addChip.top, closeTo(floorsChip.top, 0.5));
    // The text of "+ Custom field" lines up with Floors'.
    expect(
      tester.getRect(find.text(Strings.addCustomField)).center.dy,
      closeTo(floors.center.dy, 0.5),
    );
  });

  // Sprint 9, boards 170 and 174. Here and not in the feature tests: their
  // test font has taller lines, which hid a box 2 dp too low. The outline is
  // measured as it is painted; the field itself can be higher.
  for (final (name, profile, editor) in [
    ('Rating page (170)', SampleProfile.coreUnrated, false),
    ('Finished Routine page, editing (174)', SampleProfile.coreRated, true),
  ]) {
    testWidgets('$name: the note box is drawn 84 dp high and grows', (
      tester,
    ) async {
      await _open(tester, profile, (db) async {
        final runs = await db.select(db.routineCompletions).get();
        final id = runs
            .reduce((a, b) => a.finishedAt > b.finishedAt ? a : b)
            .id;
        return editor ? Routes.finishedRoutine(id) : Routes.rateRoutine(id);
      }, clock: FakeClock(coreDayNow));
      if (editor) {
        await tester.tap(find.bySemanticsLabel(Strings.editRating));
        await settle(tester);
      }
      final box = find.byType(TextField);
      Future<double> heightOf(String note) async {
        await tester.enterText(box, note);
        await settle(tester);
        // Material's private widget that paints the fill and the outline.
        final outline = find.descendant(
          of: box,
          matching: find.byWidgetPredicate(
            (w) => '${w.runtimeType}' == '_BorderContainer',
          ),
        );
        return tester.getSize(outline).height;
      }

      expect(await heightOf(''), closeTo(84, 0.5));
      expect(await heightOf('one\ntwo'), closeTo(84, 0.5));
      // One more line of 22.
      expect(await heightOf('one\ntwo\nthree'), closeTo(106, 0.5));
    });
  }
}
