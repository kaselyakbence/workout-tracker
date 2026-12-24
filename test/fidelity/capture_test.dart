// Screenshot harness for the visual fidelity protocol.
//
// Renders the real app (real fonts, seeded WIREFRAME_SAMPLE_DATA profiles)
// at the wireframe size, 390 x 844 dp, in dark and light, and writes PNGs:
//
//   CAPTURE_DIR=/some/dir flutter test test/fidelity/capture_test.dart
//
// Skipped unless CAPTURE_DIR is set, so it never runs in the normal suite.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/finish_celebration.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_theme.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/repositories/drift_settings_repository.dart';
import 'package:workoutlog/debug/sample_data.dart';
import 'package:workoutlog/domain/ads.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';
import 'package:workoutlog/domain/finish_motion.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/presets.dart';
import 'package:workoutlog/domain/settings/appearance.dart';
import 'package:workoutlog/features/hold/hold_controller.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';
import 'package:workoutlog/features/routines/exercise_picker_sheet.dart';
import 'package:workoutlog/features/settings/reminders_card.dart';
import 'package:workoutlog/features/tools/import_export/import_export_dialog.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';
import 'package:workoutlog/shared/widgets/app_switch.dart';
import 'package:workoutlog/shared/widgets/confirm_dialog.dart';
import 'package:workoutlog/shared/widgets/date_time_button.dart';
import 'package:workoutlog/shared/widgets/line_chart.dart';
import 'package:workoutlog/shared/widgets/lolli_chart.dart';
import 'package:workoutlog/shared/widgets/pill_chip.dart';

import '../helpers/categories.dart';
import '../helpers/fake_ads_gateway.dart';
import '../helpers/fake_app_icon_switcher.dart';
import '../helpers/fake_clock.dart';
import '../helpers/fake_timer_notifier.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

final _outDir = Platform.environment['CAPTURE_DIR'];
const _scale = 1080 / 390; // the AVD's px per dp

// Robustness checks: CAPTURE_WIDTH=360, CAPTURE_TEXT_SCALE=1.3 or
// CAPTURE_INSET=48 (a bottom system inset in dp), CAPTURE_BANNER=90.
// Defaults: the wireframe, no banner.
double _env(String name, double fallback) =>
    double.tryParse(Platform.environment[name] ?? '') ?? fallback;
final _width = _env('CAPTURE_WIDTH', 390);
final _textScale = _env('CAPTURE_TEXT_SCALE', 1);
final _inset = _env('CAPTURE_INSET', 0);
// CAPTURE_BANNER=50|56|90 puts the sample banner on every screen (V6).
final _banner = _env('CAPTURE_BANNER', 0).toInt();
// CAPTURE_PALETTE=cobalt|blush|forest|neon picks the theme (W3, THEME-1); the
// loop below gives its dark and light. Use one CAPTURE_DIR per palette.
final _palette = ThemeId.values.byName(
  Platform.environment['CAPTURE_PALETTE'] ?? ThemeId.defaultValue.name,
);
// CAPTURE_UNITS=metric shows kg and km with whole-kg sample weights (the
// store screenshots); the default is the wireframes' lb.
final _metric = Platform.environment['CAPTURE_UNITS'] == 'metric';

/// Switches a seeded profile to kg and km, rounding its weights to whole kg.
Future<void> _toMetric(AppDatabase db, TestRepos r) async {
  await r.settings.setWeightUnit(WeightUnit.kg);
  await r.settings.setDistanceUnit(DistanceUnit.km);
  await db.customStatement('UPDATE exercises SET weight_unit = NULL');
  await db.customStatement(
    'UPDATE sets SET weight_kg = round(weight_kg) WHERE weight_kg IS NOT NULL',
  );
}

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f'));
    }
    await loader.load();
  }

  await family('Manrope', [
    'Manrope-Regular.ttf',
    'Manrope-Medium.ttf',
    'Manrope-SemiBold.ttf',
    'Manrope-Bold.ttf',
  ]);
  await family('JetBrainsMono', ['JetBrainsMono-Medium.ttf']);
}

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await _frame(tester, name);
}

/// Captures the current frame as is, mid-animation.
Future<void> _frame(WidgetTester tester, String name) async {
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  final size = view.size;
  await tester.runAsync(() async {
    // The root layer already scales by the device pixel ratio.
    final image = await layer.toImage(Offset.zero & (size * _scale));
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_outDir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// Seeds [profile], pumps the app at [location] and returns the database.
Future<AppDatabase> _open(
  WidgetTester tester,
  SampleProfile profile,
  ModeSetting theme,
  Future<String> Function(AppDatabase db) location, {
  bool legalNotice = false,
  int? banner,
  bool adsRemoved = false,
  List<RewardedOutcome> rewarded = const [RewardEarned()],
  FakeAppIconSwitcher? icons,
  FakeTimerNotifier? notifier,
  FakeClock? clock,
}) async {
  // CAPTURE_BANNER wins, so a variant run covers every capture.
  final bannerDp = _banner > 0 ? _banner : banner;
  tester.view.physicalSize = Size(_width * _scale, 844 * _scale);
  tester.view.devicePixelRatio = _scale;
  if (_inset > 0) {
    final padding = FakeViewPadding(bottom: _inset * _scale);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
  }
  tester.platformDispatcher.textScaleFactorTestValue = _textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final db = openTestDb();
  final route = (await tester.runAsync(() async {
    await seedSampleProfile(db, profile);
    final r = TestRepos.over(db, FakeClock(sampleNow));
    await r.settings.setMode(theme);
    await r.settings.setThemeId(_palette);
    if (_metric) await _toMetric(db, r);
    if (adsRemoved) await r.install.setAdsRemoved(true);
    return location(db);
  }))!;
  await pumpApp(
    tester,
    db: db,
    clock: clock ?? FakeClock(sampleNow),
    location: route,
    legalNotice: legalNotice,
    icons: icons,
    notifier: notifier,
    ads: FakeAdsGateway(
      banners: [
        if (bannerDp == null)
          const BannerNoFill()
        else
          BannerReady(heightDp: bannerDp, creative: AdCreative.first),
      ],
      sampleView: true,
      rewarded: rewarded,
      fullScreen: true,
    ),
  );
  await settle(tester);
  return db;
}

Future<String> _exerciseId(AppDatabase db, String name) async {
  final row = await (db.select(
    db.exercises,
  )..where((x) => x.name.equals(name))).getSingle();
  return row.id;
}

/// Bench Press with its own rest time of 1:45 (sprint 8 appendix 4, the
/// pop-up boards 151, 152 and 154); the sample's is 2:00.
Future<String> _benchAt145(AppDatabase db) async {
  final id = await _exerciseId(db, 'Bench Press');
  await db.customStatement(
    'UPDATE exercises SET rest_seconds_v4 = 105 WHERE id = ?',
    [id],
  );
  return id;
}

Future<String> _latestCompletionId(AppDatabase db) async {
  final row =
      await (db.select(db.routineCompletions)
            ..orderBy([(c) => OrderingTerm.desc(c.finishedAt)])
            ..limit(1))
          .getSingle();
  return row.id;
}

Future<String> _routineId(AppDatabase db, String name) async {
  final row = await (db.select(
    db.routines,
  )..where((x) => x.name.equals(name))).getSingle();
  return row.id;
}

void main() {
  setUpAll(_loadFonts);
  final skip = _outDir == null ? 'Set CAPTURE_DIR to capture screens' : null;

  for (final theme in ModeSetting.values.where(
    (t) => t != ModeSetting.system,
  )) {
    final th = theme.name;

    testWidgets('exercises, drawer, new exercise ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.exercises,
      );
      await _shot(tester, '03-exercises-$th');
      await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
      await _shot(tester, '02-drawer-$th');
      // Sprint 5: the Remove ads switch on (board 86), then off again.
      await tester.tap(find.text(Strings.removeAds));
      await settle(tester);
      await _shot(tester, '86-menu-adsoff-$th');
      await tester.tap(find.text(Strings.adsOff));
      await settle(tester);
      // Close the menu on the scrim, 20 dp in from the right at any width.
      final width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      await tester.tapAt(Offset(width - 20, 400));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(Strings.newExercise));
      await _shot(tester, '04-newexercise-$th');
    });

    testWidgets('sprint 4: pager mid-swipe 54 ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.exercises,
      );
      // A third of the way from Exercises to Cardio, finger still down.
      final g = await tester.startGesture(const Offset(330, 500));
      await g.moveBy(const Offset(-20, 0));
      await tester.pump();
      await g.moveBy(const Offset(-110, 0));
      await _shot(tester, '54-pager-swipe-$th');
      // Screen 54's frame: Cardio 64 % on screen, only its segment lit.
      await g.moveBy(const Offset(-120, 0));
      await _shot(tester, '54c-pager-swipe-cardio64-$th');
      await g.moveBy(const Offset(120, 0));
      // Towards Home: the + fades.
      await g.moveBy(const Offset(130 + 160, 0));
      await _shot(tester, '54b-pager-swipe-home-$th');
      await g.up();
      await tester.pumpAndSettle();
    });

    testWidgets(
      'category filter, rename mode and dialogs ($th)',
      skip: skip != null,
      (tester) async {
        await _open(
          tester,
          SampleProfile.base,
          theme,
          (_) async => Routes.exercises,
        );
        final pill = find.bySemanticsLabel(
          Strings.categoryFilterLabel(Strings.categoryFilterAll),
        );
        await tester.tap(pill);
        await _shot(tester, '49-categoryfilter-$th');
        await tester.tap(find.bySemanticsLabel(RegExp(r'^Chest, ')));
        await _shot(tester, '48-exercises-chest-$th');
        await tester.tap(find.byTooltip(Strings.newExercise));
        // FIX-25: the filter's category is preselected.
        await _shot(tester, '58-newexercise-fromfilter-$th');
        await tester.tap(find.text(Strings.newChip));
        await _shot(tester, '50-newcategory-$th');
        // FIX-30d: the built-in Cardio chip's name is taken.
        await tester.enterText(find.byType(TextField).last, 'Cardio');
        await tester.tap(find.text(Strings.save).last);
        await _shot(tester, '50b-newcategory-cardio-$th');
        await tester.tap(find.text(Strings.cancel).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(Strings.rename));
        await _shot(tester, '04b-newexercise-rename-$th');
        await tester.tap(
          find.bySemanticsLabel(Strings.renameCategoryLabel('Chest')),
        );
        await _shot(tester, '51-renamecategory-$th');
      },
    );

    testWidgets('settings categories ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.settingsCategories,
      );
      await _shot(tester, '52-settingscategories-$th');
      await tester.tap(find.bySemanticsLabel(Strings.showCategory('Chest')));
      await settle(tester);
      await _shot(tester, '52b-settingscategories-chest-off-$th');
    });

    testWidgets('settings ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.settings,
        adsRemoved: true,
      );
      await _shot(tester, '13-settings-$th');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await _shot(tester, '13b-settings-bottom-$th');
      // The switch's off state (wireframe 13's toggle).
      await tester.tap(find.bySemanticsLabel(Strings.settingsAutoStart));
      await tester.pumpAndSettle();
      await _shot(tester, '13c-settings-autostart-off-$th');
      // The end of the list: no Help card in release builds (FIX-47).
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -800));
      await _shot(tester, '13d-settings-end-$th');
    });

    // X6 (boards 110 to 112, REM-2, REM-7): the REMINDERS card on, the
    // permission question, and notifications refused.
    testWidgets('settings reminders ($th)', skip: skip != null, (tester) async {
      final card = find.byType(RemindersCard);
      final toggle = find.descendant(
        of: card,
        matching: find.byType(AppSwitch),
      );
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (db) async {
          await TestRepos.over(
            db,
            FakeClock(sampleNow),
          ).install.setStreakReminders(true);
          return Routes.settings;
        },
        adsRemoved: true,
        notifier: FakeTimerNotifier(allowed: true),
      );
      await reveal(tester, find.text(Strings.streakSaver));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await _shot(tester, '110-settings-reminders-on-$th');
      await tester.tap(toggle);
      await settle(tester);
      await _shot(tester, '110b-settings-reminders-off-$th');

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.settings,
        adsRemoved: true,
        notifier: FakeTimerNotifier(grantNotifications: false),
      );
      await reveal(tester, find.text(Strings.streakSaver));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await settle(tester);
      await _shot(tester, '111-reminders-dialog-$th');
      await tester.tap(find.text(Strings.continueLabel));
      await settle(tester);
      await reveal(tester, find.text(Strings.streakSaver));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await _shot(tester, '112-settings-reminders-denied-$th');
    });

    // Sprint 7 (THEME-13, FIX-55, board 100): the compact Appearance card,
    // with this capture's Mode, then System ("Follows your phone"), then
    // another theme selected.
    testWidgets('settings appearance ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.settings,
        adsRemoved: true,
      );
      await _shot(tester, '100-settings-appearance-$th');
      await tester.tap(find.text(Strings.modeSystem));
      await settle(tester);
      await _shot(tester, '100b-settings-appearance-system-$th');
      await tester.tap(find.text(Strings.themeName(ThemeId.forest)).last);
      await settle(tester);
      await _shot(tester, '100c-settings-appearance-forest-$th');
      // X2 (board 101, THEME-14): Neon selected, the ring in primaryText.
      await tester.tap(
        find.bySemanticsLabel(Strings.themeCardLabel(ThemeId.neon)),
      );
      await settle(tester);
      await _shot(tester, '101-settings-appearance-neon-system-$th');
      await tester.tap(find.text(Strings.modeLight));
      await settle(tester);
      await _shot(tester, '101-settings-appearance-neon-light-$th');
    });

    // V7 (81, SUP-1 to SUP-5): the SUPPORT card's states and the flow,
    // with ads on and no banner loaded (81's banner is the 'banner' test).
    for (final (shot, profile) in [
      ('81c-settings-support-two', SampleProfile.supportTwo),
      ('81d-settings-support-capped', SampleProfile.supportCapped),
      ('81e-settings-support-yesterday', SampleProfile.supportYesterday),
    ]) {
      testWidgets('support $shot ($th)', skip: skip != null, (tester) async {
        await _open(tester, profile, theme, (_) async => Routes.settings);
        await _shot(tester, '$shot-$th');
      });
    }

    // Not wireframed (ICON-6): leaving Settings after a theme change.
    testWidgets('icon notice ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.settings,
        icons: FakeAppIconSwitcher(
          ThemeId.values.firstWhere((t) => t != _palette),
        ),
      );
      await tester.tap(find.bySemanticsLabel(Strings.a11yBack));
      await settle(tester);
      await _shot(tester, '95b-icon-notice-$th');
    });

    testWidgets('support flow ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.settings,
        banner: _banner > 0 ? _banner : 56,
        rewarded: const [RewardEarned(), RewardedNoFill()],
      );
      await tester.tap(find.text(Strings.supportDeveloper));
      await settle(tester);
      await _shot(tester, '81f-support-dialog-$th');
      await tester.tap(find.text(Strings.watchSampleAd));
      await settle(tester);
      await _shot(tester, '81g-sample-ad-5-$th');
      await tester.pump(const Duration(seconds: 3));
      await _shot(tester, '81h-sample-ad-2-$th');
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      await _shot(tester, '81i-support-thanks-$th');
      await tester.tap(find.text(Strings.a11yClose));
      await settle(tester);
      await tester.tap(find.text(Strings.supportDeveloper));
      await settle(tester);
      await tester.tap(find.text(Strings.watchSampleAd));
      await settle(tester);
      await _shot(tester, '81j-support-noad-$th');
    });

    // Sprint 5 (84, PRIV-1): the ABOUT card after Help.
    testWidgets('settings about ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.settings,
        adsRemoved: true,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await tester.pumpAndSettle();
      await _shot(tester, '84-settings-about-$th');
    });

    // PRIV-3 with the flag on (off in the app; not wireframed).
    testWidgets('settings legal notice ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.settings,
        legalNotice: true,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await tester.pumpAndSettle();
      await _shot(tester, '84b-settings-about-legal-$th');
      await tester.tap(find.text(Strings.legalNotice));
      await tester.pumpAndSettle();
      await _shot(tester, '84c-legal-notice-$th');
    });

    testWidgets('load presets ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.presets,
        theme,
        (_) async => Routes.loadPresets,
      );
      await _shot(tester, '63-load-presets-$th');
      await tester.tap(find.text(Strings.review));
      await tester.pumpAndSettle();
      await _shot(tester, '64-preset-preview-$th');
      await tester.tap(find.text(Strings.back).last);
      await tester.pumpAndSettle();
      // Routines and Gym basics unticked: no tag, plain outlines.
      await tester.tap(find.text(Strings.presetPack(PresetPack.routines)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.presetPack(PresetPack.gymBasics)));
      await _shot(tester, '63b-load-presets-unticked-$th');
    });

    testWidgets('first run ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.firstRun,
        theme,
        (_) async => Routes.firstRun,
      );
      await _shot(tester, '59-welcome-$th');
      await tester.tap(find.text(Strings.getStarted));
      await tester.pumpAndSettle();
      await _shot(tester, '87-look-$th');
      await tester.tap(find.text(Strings.continueLabel));
      await tester.pumpAndSettle();
      await _shot(tester, '60-units-$th');
      await tester.tap(find.text('lb'));
      await tester.tap(find.text(Strings.sunday));
      await tester.pumpAndSettle();
      await _shot(tester, '60b-units-lb-sunday-$th');
      await tester.tap(find.text(Strings.continueLabel));
      await tester.pumpAndSettle();
      await _shot(tester, '61-start-$th');
    });

    testWidgets('pick your look tapped ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.firstRun,
        theme,
        (_) async => Routes.firstRunLook,
      );
      await tester.tap(find.text(Strings.themeName(ThemeId.blush)));
      await tester.pumpAndSettle();
      await _shot(tester, '88-look-blush-$th');
      // X2 (THEME-14): the fourth card, Neon, selected.
      await tester.tap(find.text(Strings.themeName(ThemeId.neon)));
      await tester.pumpAndSettle();
      await _shot(tester, '88b-look-neon-$th');
    });

    testWidgets('choose presets ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.firstRun,
        theme,
        (_) async => Routes.firstRunPresets,
      );
      await _shot(tester, '62-choose-presets-$th');
    });

    testWidgets('hidden items ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.settingsHidden,
      );
      await _shot(tester, '28-hidden-$th');
      await tester.tap(find.text(Strings.restore).first);
      await settle(tester);
      await _shot(tester, '28b-hidden-restored-$th');
    });

    testWidgets('edit exercise and hide dialog ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (db) async => Routes.editExercise(await _exerciseId(db, 'Bench Press')),
      );
      await _shot(tester, '26-editexercise-$th');
      await tester.tap(find.text(Strings.hideExercise));
      await _shot(tester, '26b-hidedialog-$th');
      await tester.tap(find.text(Strings.cancel));
      await tester.pumpAndSettle();
      // DISC-1: a change, then the X.
      await tester.enterText(
        find.widgetWithText(TextField, 'Bench Press'),
        'Bench Press 2',
      );
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await _shot(tester, '26c-discard-$th');
    });

    testWidgets(
      'cardio list, new activity, custom field ($th)',
      skip: skip != null,
      (tester) async {
        await _open(
          tester,
          SampleProfile.base,
          theme,
          (_) async => Routes.cardio,
        );
        await _shot(tester, '45-cardio-$th');
        // FIX-35: the search line filters by name.
        await tester.enterText(find.byType(TextField), 'tread');
        await _shot(tester, '45b-cardio-search-$th');
        await tester.enterText(find.byType(TextField), 'zzz');
        await _shot(tester, '45c-cardio-search-nomatch-$th');
        await tester.enterText(find.byType(TextField), '');
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip(Strings.newCardioActivity));
        await _shot(tester, '47-newcardio-$th');
        await tester.tap(find.text('Speed'));
        await tester.tap(find.text('Incline'));
        await _shot(tester, '47b-newcardio-chips-$th');
        await tester.tap(find.text(Strings.addCustomField));
        await _shot(tester, '44b-customfield-new-$th');
      },
    );

    testWidgets('cardio empty ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.empty,
        theme,
        (_) async => Routes.cardio,
      );
      await _shot(tester, '46-cardio-empty-$th');
    });

    // Sprint 7, X4: records (boards 104, 105, 107).
    testWidgets('records history ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.records,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
      );
      await tester.tap(find.text(Strings.tabHistory));
      await _shot(tester, '105-records-history-$th');
    });

    testWidgets('records home ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.records,
        theme,
        (_) async => Routes.home,
      );
      await _shot(tester, '107-records-home-$th');
    });

    for (final ads in [false, true]) {
      final tag = ads ? 'ads-' : '';
      testWidgets('record sheet $tag($th)', skip: skip != null, (tester) async {
        await _open(
          tester,
          SampleProfile.recordFinish,
          theme,
          (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
          banner: ads ? 56 : null,
        );
        await tester.tap(find.text(Strings.finishExercise));
        await settle(tester);
        await _shot(tester, '104-record-sheet-$tag$th');
      });
    }

    // X5: the Tools tile (108), the Records screen (106) and the details
    // sheet (109), with and without the banner; the History jump (PR-9).
    testWidgets('tools with records ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.recordsList,
        theme,
        (_) async => Routes.tools,
      );
      await _shot(tester, '108-tools-records-$th');
    });

    for (final ads in [false, true]) {
      final tag = ads ? 'ads-' : '';
      testWidgets('records list $tag($th)', skip: skip != null, (tester) async {
        await _open(
          tester,
          SampleProfile.recordsList,
          theme,
          (_) async => Routes.toolsRecords,
          banner: ads ? 56 : null,
        );
        await _shot(tester, '106-records-list-$tag$th');
        await tester.tap(find.text('Bench Press'));
        await _shot(tester, '109-record-details-$tag$th');
      });
    }

    testWidgets('records list states ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.recordsList,
        theme,
        (_) async => Routes.toolsRecords,
      );
      await tester.tap(find.text(Strings.recordsRanges[1]));
      await _shot(tester, '106b-records-30days-$th');
      await tester.tap(find.text(Strings.recordsRanges[0]));
      await tester.enterText(find.byType(TextField), 'press');
      await _shot(tester, '106c-records-search-$th');
      await tester.enterText(find.byType(TextField), 'xyz');
      await _shot(tester, '106d-records-nomatch-$th');
      await tester.enterText(find.byType(TextField), '');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pull-Up'));
      await _shot(tester, '109b-record-details-repsonly-$th');
    });

    testWidgets('records empty ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.empty,
        theme,
        (_) async => Routes.toolsRecords,
      );
      await _shot(tester, '106e-records-empty-$th');
    });

    testWidgets('record history jump ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.recordsList,
        theme,
        (_) async => Routes.toolsRecords,
      );
      await tester.tap(find.text('Bench Press'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.recordHeaviestWeight));
      // Mid-flash, after the jump and the sheet's close (the sessions load
      // in real async; the flash runs on the fake clock).
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 60));
      }
      await _frame(tester, '109c-record-history-jump-$th');
      await tester.pumpAndSettle();
    });

    testWidgets('record sheet to details ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.recordFinish,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
      );
      await tester.tap(find.text(Strings.finishExercise));
      await settle(tester);
      await tester.tap(find.text(Strings.recordHeaviestWeight));
      await _shot(tester, '104b-record-sheet-details-$th');
    });

    testWidgets('cardio activity tabs ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (db) async =>
            Routes.cardioActivity(await _exerciseId(db, 'Stairmaster')),
      );
      await _shot(tester, '29-cardio-log-$th');
      await tester.tap(find.byType(DateTimeButton));
      await _shot(tester, '29b-cardio-datetime-$th');
      await tester.tap(find.text(Strings.cancel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.tabHistory));
      await _shot(tester, '29c-cardio-history-$th');
      await tester.tap(find.bySemanticsLabel(Strings.editSession).first);
      await _shot(tester, '29d-cardio-editsession-$th');
      Navigator.of(tester.element(find.text(Strings.titleEditSession))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.tabGraph));
      await tester.pumpAndSettle();
      for (final chip in ['Duration', 'Level', 'Calories', 'Floors']) {
        await tester.tap(find.widgetWithText(PillChip, chip));
        await _shot(tester, '29e-cardio-graph-${chip.toLowerCase()}-$th');
      }
    });

    testWidgets(
      'edit cardio activity and custom field ($th)',
      skip: skip != null,
      (tester) async {
        await _open(
          tester,
          SampleProfile.base,
          theme,
          (db) async => Routes.editCardio(await _exerciseId(db, 'Stairmaster')),
        );
        await _shot(tester, '30-editcardio-$th');
        await tester.tap(
          find.bySemanticsLabel(Strings.editCustomField('Floors')),
        );
        await _shot(tester, '44-customfield-$th');
        await tester.tap(find.text(Strings.cancel).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(Strings.hideActivity));
        await _shot(tester, '30b-hideactivity-$th');
        await tester.tap(find.text(Strings.cancel));
        await tester.pumpAndSettle();
        // DISC-1: a change, then the X.
        await tester.tap(find.text('Heart rate'));
        await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
        await _shot(tester, '30c-discard-$th');
      },
    );

    testWidgets('cardio draft on Home ($th)', skip: skip != null, (
      tester,
    ) async {
      final db = await _open(
        tester,
        SampleProfile.plainHome,
        theme,
        (_) async => Routes.home,
      );
      await tester.runAsync(() async {
        final r = TestRepos.over(db, FakeClock(sampleNow));
        // The Bench Press draft expires first and would own the banner.
        final bench = await r.entries.draftFor(
          await _exerciseId(db, 'Bench Press'),
        );
        await r.entries.discardDraft(bench!.entry.id);
        final id = await _exerciseId(db, 'Treadmill');
        final fields = await r.cardioFields.fields(id);
        await r.entries.saveCardioDraft(
          exerciseId: id,
          data: CardioData(durationSeconds: 1200, values: {fields.first.id: 9}),
          performedAt: ZonedInstant.fromDateTime(sampleNow),
        );
      });
      await settle(tester);
      await _shot(tester, '14c-home-cardiodraft-$th');
      await tester.tap(find.textContaining('Treadmill · 20:00'));
      await _shot(tester, '14d-unfinished-cardio-$th');
    });

    testWidgets('empty exercises ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.empty,
        theme,
        (_) async => Routes.exercises,
      );
      await _shot(tester, '16-exercises-empty-$th');
    });

    // V6: the with-ads boards (75, 76, 79, 80, 81, 85), a 56 dp banner.
    for (final (shot, profile, Future<String> Function(AppDatabase) route) in [
      ('79-home-ads', SampleProfile.base, (_) async => Routes.home),
      ('80-exercises-ads', SampleProfile.base, (_) async => Routes.exercises),
      ('81-settings-ads', SampleProfile.base, (_) async => Routes.settings),
      (
        '75-log-ads',
        SampleProfile.log,
        (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
      ),
      (
        '76-log-routine-ads',
        SampleProfile.routineLog,
        (db) async =>
            Routes.exerciseInRun(await _exerciseId(db, 'Bench Press')),
      ),
      // Sprint 6 (FIX-41a): the cardio Log keeps the plain line too.
      (
        '76b-cardio-log-ads',
        SampleProfile.base,
        (db) async =>
            Routes.cardioActivity(await _exerciseId(db, 'Stairmaster')),
      ),
      // Sprint 7 (ADS-19): the routine in progress and the weight entry
      // keep the gap with a plain line (boards 102, 103).
      ('102-run-ads', SampleProfile.routineRun, (_) async => Routes.routineRun),
      ('103-weight-ads', SampleProfile.base, (_) async => Routes.toolsWeight),
    ]) {
      testWidgets('banner $shot ($th)', skip: skip != null, (tester) async {
        await _open(
          tester,
          profile,
          theme,
          route,
          banner: _banner > 0 ? _banner : 56,
        );
        await _shot(tester, '$shot-$th');
        if (shot == '79-home-ads') {
          await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
          await settle(tester);
          await _shot(tester, '85-menu-adson-$th');
        } else if (shot == '80-exercises-ads') {
          await openCategoryFilter(tester);
          await _shot(tester, '80b-exercises-ads-sheet-$th');
        } else if (shot == '75-log-ads') {
          await tester.tap(find.bySemanticsLabel(Strings.useLb));
          await settle(tester);
          await _shot(tester, '75b-log-ads-lb-$th');
          await tester.tap(find.text(Strings.tabHistory));
          await settle(tester);
          await _shot(tester, '75c-history-ads-$th');
        }
      });
    }

    // Storyboards 97 and 98 (ANIM-1, ANIM-2): frames at the boards'
    // moments, over the screen each finish lands on, with the ad strip.
    for (final (kind, profile, reduced, moments) in [
      (FinishKind.exercise, SampleProfile.base, false, [150, 350, 600, 750]),
      (FinishKind.exercise, SampleProfile.base, true, [100]),
      (
        FinishKind.routine,
        SampleProfile.routineRun,
        false,
        [200, 500, 800, 1100, 1400],
      ),
      (FinishKind.routine, SampleProfile.routineRun, true, [110, 600]),
    ]) {
      final name =
          '${kind == FinishKind.exercise ? '97-finish-exercise' : '98-finish-routine'}'
          '${reduced ? '-reduced' : ''}';
      testWidgets('finish $name ($th)', skip: skip != null, (tester) async {
        if (reduced) {
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
        }
        await _open(
          tester,
          profile,
          theme,
          (_) async =>
              kind == FinishKind.exercise ? Routes.home : Routes.routineRun,
          banner: _banner > 0 ? _banner : 56,
        );
        ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
            .read(finishCelebrationProvider.notifier)
            .play(kind, routineName: 'Push day');
        await tester.pump();
        var at = 0;
        for (final ms in moments) {
          await tester.pump(Duration(milliseconds: ms - at));
          at = ms;
          await _frame(tester, '$name-${ms}ms-$th');
        }
        await tester.pumpAndSettle();
      });
    }

    testWidgets('log ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.log,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
      );
      await _shot(tester, '07-log-$th');
      await tester.tap(find.bySemanticsLabel(Strings.useLb));
      await settle(tester);
      await _shot(tester, '07b-log-lb-$th');
      // Wireframe 57: editing set 3 (FIX-33).
      await tester.tap(find.bySemanticsLabel(Strings.editSet(3)));
      await settle(tester);
      await _shot(tester, '57-log-editset-$th');
      await tester.tap(find.bySemanticsLabel(Strings.cancelEditingSet));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.useKg));
      await tester.tap(find.byType(DateTimeButton));
      await settle(tester);
      await _shot(tester, '41-datetime-modal-$th');
    });

    // Sprint 6 (W7): the other animations, mid-way (MotionRules, 96).
    testWidgets('w7 motion frames ($th)', skip: skip != null, (tester) async {
      Future<void> write() => tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await _open(
        tester,
        SampleProfile.log,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
      );
      // ANIM-6: a new set half-way in, its numbers rolling up.
      await tester.tap(find.text(Strings.addSet));
      await write();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      await _frame(tester, '96-newset-110ms-$th');
      await tester.pumpAndSettle();
      // ANIM-9: set 2 half collapsed.
      await tester.tap(find.bySemanticsLabel(Strings.deleteSet(2)));
      await write();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      await _frame(tester, '96-rowcollapse-110ms-$th');
      await tester.pumpAndSettle();
      // ANIM-7: the kg | lb pill cross-fading.
      await tester.tap(find.bySemanticsLabel(Strings.useLb));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      await _frame(tester, '96-unitswitch-75ms-$th');
      await tester.pumpAndSettle();
      // ANIM-7: a button pressed in.
      final press = await tester.startGesture(
        tester.getCenter(find.text(Strings.addSet)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await _frame(tester, '96-button-pressed-$th');
      await press.cancel();
      await tester.pumpAndSettle();
      ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      ).read(restTimerProvider.notifier).reset();
      await tester.pumpAndSettle();
    });

    testWidgets('w7 motion frames, title ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.exercises,
        adsRemoved: true,
      );
      // ANIM-8: the page title cross-fading past the halfway point.
      final g = await tester.startGesture(const Offset(330, 500));
      await g.moveBy(const Offset(-20, 0));
      await tester.pump();
      await g.moveBy(const Offset(-200, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      await _frame(tester, '96-title-110ms-$th');
      await g.up();
      await tester.pumpAndSettle();
    });

    testWidgets('w7 motion frames, settings ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.settings,
        adsRemoved: true,
      );
      // ANIM-7: the switch's knob and a segment's highlight half-way.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(Strings.settingsAutoStart));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      await _frame(tester, '96-switch-75ms-$th');
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Sun'));
      await tester.tap(find.text('Sun'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      await _frame(tester, '96-segment-75ms-$th');
      await tester.pumpAndSettle();
    });

    testWidgets('log, time changed ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.logChanged,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
      );
      await _shot(tester, '42-log-changed-$th');
      await tester.tap(find.byType(DateTimeButton));
      await settle(tester);
      await _shot(tester, '41b-datetime-modal-changed-$th');
    });

    testWidgets(
      'history, edit session, delete dialog ($th)',
      skip: skip != null,
      (tester) async {
        await _open(
          tester,
          SampleProfile.base,
          theme,
          (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
        );
        await tester.tap(find.text(Strings.tabHistory));
        await settle(tester);
        await _shot(tester, '08-history-$th');
        await tester.tap(find.bySemanticsLabel(Strings.editSession).first);
        await settle(tester);
        await _shot(tester, '25-editsession-$th');
        await tester.tap(find.text(Strings.deleteSession));
        await _shot(tester, '25b-deletedialog-$th');
      },
    );

    testWidgets('graph ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.graph,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
      );
      await tester.tap(find.text(Strings.tabGraph));
      await settle(tester);
      await _shot(tester, '09-graph-$th');
    });

    testWidgets('history and graph empty ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.logEmpty,
        theme,
        (db) async =>
            Routes.exercise(await _exerciseId(db, 'Incline Dumbbell Press')),
      );
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      await _shot(tester, '19-history-empty-$th');
      await tester.tap(find.text(Strings.tabGraph));
      await settle(tester);
      await _shot(tester, '20-graph-empty-$th');
    });

    // Sprint 8, Y2: the typed-time pop-up (POP-1 to POP-5; boards 151 to
    // 154) and Home after the N58 fix. A 261 dp inset stands in for the
    // number keyboard the boards draw (POP-1: the pop-up sits above it).
    void keyboard(WidgetTester tester) =>
        tester.view.viewInsets = const FakeViewPadding(bottom: 261 * _scale);

    testWidgets('typed time: rest timer ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.log,
        theme,
        (db) async => Routes.exercise(await _benchAt145(db)),
        banner: 56,
      );
      await tester.tap(find.bySemanticsLabel(Strings.restTimeTap('01:45')));
      keyboard(tester);
      await settle(tester);
      await _shot(tester, '151-rest-dialog-$th');
      await tester.tap(find.text(Strings.cancel));
      tester.view.resetViewInsets();
      await settle(tester);
      // 152: running at 1:12 (the timer started, then the time left set).
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      await tester.tap(find.bySemanticsLabel(Strings.startRestTimer));
      await tester.pump();
      container.read(restTimerProvider.notifier).setRemaining(72);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.bySemanticsLabel(Strings.restTimeTap('01:12')));
      keyboard(tester);
      await settle(tester);
      await _shot(tester, '152-rest-dialog-running-$th');
      await tester.tap(find.text(Strings.cancel));
      await settle(tester);
      container.read(restTimerProvider.notifier).reset();
      await tester.pump();
    });

    testWidgets('typed time: no banner ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.log,
        theme,
        (db) async => Routes.exercise(await _benchAt145(db)),
        adsRemoved: true,
      );
      await tester.tap(find.bySemanticsLabel(Strings.restTimeTap('01:45')));
      keyboard(tester);
      await settle(tester);
      await _shot(tester, '151b-rest-dialog-adsoff-$th');
    });

    testWidgets('typed time: cardio duration ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (db) async => Routes.cardioActivity(await _exerciseId(db, 'Treadmill')),
        banner: 56,
      );
      // 25:00 typed first, as the board's card shows.
      Future<void> typeDuration(String min, String sec) async {
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(fields.evaluate().length - 2), min);
        await tester.enterText(fields.last, sec);
        await tester.tap(find.text(Strings.save));
        await settle(tester);
      }

      await tester.tap(
        find.bySemanticsLabel(
          RegExp('^${Strings.fieldDuration} .*Tap to type'),
        ),
      );
      await settle(tester);
      await typeDuration('25', '00');
      await tester.tap(
        find.bySemanticsLabel(
          RegExp('^${Strings.fieldDuration} .*Tap to type'),
        ),
      );
      keyboard(tester);
      await settle(tester);
      await _shot(tester, '153-cardio-duration-dialog-$th');
      await typeDuration('100', '00');
      tester.view.resetViewInsets();
      await settle(tester);
      await _shot(tester, '153b-cardio-duration-100min-$th');
    });

    testWidgets('typed time: edit exercise ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (db) async => Routes.editExercise(await _benchAt145(db)),
      );
      // At 1.3x the row sits below the fold (Count and Use weight, Y4).
      await tester.ensureVisible(
        find.text(Strings.fieldRestTime, skipOffstage: false),
      );
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.restTimeTap('01:45')));
      keyboard(tester);
      await settle(tester);
      await _shot(tester, '154-edit-rest-dialog-$th');
    });

    testWidgets('home after the N58 fix ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.homeLateSave,
        theme,
        (_) async => Routes.home,
      );
      await _shot(tester, '01s8-home-latesave-$th');
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -700));
      await settle(tester);
      await _shot(tester, '01s8b-home-latesave-end-$th');
    });

    // Sprint 9, Z1: the rating page (boards 170, 171, sprint 9 appendix 1).
    for (final (ads, int? banner) in const [('ads-off', null), ('ads', 56)]) {
      testWidgets('rate routine $ads ($th)', skip: skip != null, (
        tester,
      ) async {
        await _open(
          tester,
          SampleProfile.coreUnrated,
          theme,
          (db) async => Routes.rateRoutine(await _latestCompletionId(db)),
          clock: FakeClock(coreDayNow),
          banner: banner,
        );
        await _shot(tester, '170-rate-$ads-$th');
        await tester.tap(find.byKey(const ValueKey('star4')));
        await tester.enterText(find.byType(TextField), coreDayNote);
        await _shot(tester, '171-rated-$ads-$th');
        if (banner != null) return;
        // The keyboard: the buttons move above it.
        tester.view.viewInsets = const FakeViewPadding(bottom: 300 * _scale);
        await _shot(tester, '171b-rated-keyboard-$th');
        tester.view.viewInsets = FakeViewPadding.zero;
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.drag(
          find.byType(CustomScrollView).last,
          const Offset(0, -900),
        );
        await _shot(tester, '171c-rated-end-$th');
        await tester.binding.handlePopRoute();
        await _shot(tester, '171d-rated-discard-$th');
      });
    }

    // Not wireframed: cardio, a timed exercise, long names and a long note.
    testWidgets('finished routine mixed ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(tester, SampleProfile.coreRated, theme, (db) async {
        final id = await _latestCompletionId(db);
        final r = TestRepos.over(db, FakeClock(coreDayNow));
        final c = (await r.completions.watchById(id).first)!;
        final row = await r.exercises.create(
          name: 'Rowing machine',
          type: ExerciseType.cardio,
        );
        final rowing = await r.entries.saveCardioDraft(
          exerciseId: row.id,
          data: const CardioData(durationSeconds: 754, values: {}),
          performedAt: ZonedInstant(
            c.finishedAt.utcMillis,
            c.finishedAt.offsetMinutes,
          ),
        );
        final hold = await r.exercises.create(
          name: 'Single-arm suitcase hold with a very long name',
          type: ExerciseType.timed,
        );
        final held = await r.entries.addDraftSet(
          exerciseId: hold.id,
          set: const SetData.timed(durationSeconds: 75, weightKg: null),
          performedAt: c.finishedAt,
        );
        for (final e in [rowing.entry.id, held.entry.id]) {
          await r.entries.finishDraft(e);
          await (db.update(db.entries)..where((x) => x.id.equals(e))).write(
            EntriesCompanion(runId: Value(c.runId)),
          );
        }
        await (db.update(
          db.routineCompletions,
        )..where((x) => x.id.equals(id))).write(
          const RoutineCompletionsCompanion(
            routineName: Value('Upper body and core, the long version'),
            note: Value(
              'Slept badly, so I started slowly and took longer rests. The '
              'landmine work felt strong again.\n\nNext time: a wider stance '
              'for the halo, and stop one set earlier on the machine.',
            ),
          ),
        );
        return Routes.finishedRoutine(id);
      }, clock: FakeClock(coreDayNow));
      await _shot(tester, '172c-finished-mixed-$th');
    });

    // Sprint 9, Z3: the Calendar and Home by routine (boards 175 to 180).
    for (final (ads, int? banner) in const [('ads-off', null), ('ads', 56)]) {
      for (final (profile, calendar, home) in const [
        (SampleProfile.coreRated, '175-calendar-rated', '176-home-rated'),
        (
          SampleProfile.dayRoutineOther,
          '177-calendar-other',
          '177b-home-other',
        ),
        (
          SampleProfile.dayTwoRoutines,
          '178-calendar-two',
          '180-home-two-routines',
        ),
        (SampleProfile.dayOtherOnly, '179-calendar-loose', '179b-home-loose'),
        (SampleProfile.coreUnrated, '175b-calendar-unrated', null),
        (SampleProfile.dayFarApart, '178b-calendar-far', '180d-home-far'),
        (SampleProfile.daySameTwice, '178c-calendar-twice', '180e-home-twice'),
        (SampleProfile.dayCardio, '178d-calendar-cardio', '180f-home-cardio'),
      ]) {
        testWidgets(
          'day by routine $ads ${profile.name} ($th)',
          skip: skip != null,
          (tester) async {
            Future<void> open(String route) => _open(
              tester,
              profile,
              theme,
              (_) async => route,
              clock: FakeClock(profileNow(profile)),
              banner: banner,
            );
            await open(Routes.toolsCalendar);
            await _shot(tester, '$calendar-$ads-$th');
            final page = find.byType(ListView).last;
            await tester.drag(page, const Offset(0, -900));
            await _shot(tester, '$calendar-end-$ads-$th');
            if (profile == SampleProfile.coreRated) {
              // CAL-10: a day without a workout keeps its date.
              await tester.drag(page, const Offset(0, 900));
              await tester.pumpAndSettle();
              await tester.tap(
                find.bySemanticsLabel(RegExp(r'^Fri, 9 Oct 2026')),
              );
              await _shot(tester, '175c-calendar-none-$ads-$th');
            }
            await tester.pumpWidget(const SizedBox());
            await tester.pump();
            if (home == null) return;
            await open(Routes.home);
            await _shot(tester, '$home-$ads-$th');
            if (profile == SampleProfile.dayTwoRoutines) {
              // Board 180: scrolled to the end of Push day, then to the end.
              final list = find.byType(CustomScrollView).last;
              await tester.drag(list, const Offset(0, -560));
              await _shot(tester, '180b-home-two-scrolled-$ads-$th');
              await tester.drag(list, const Offset(0, -2000));
              await _shot(tester, '180c-home-two-end-$ads-$th');
            }
          },
        );
      }
    }

    // Not wireframed: long routine names beside the stars.
    testWidgets('day by routine long names ($th)', skip: skip != null, (
      tester,
    ) async {
      Future<void> open(String route) =>
          _open(tester, SampleProfile.dayTwoRoutines, theme, (db) async {
            await db
                .update(db.routineCompletions)
                .write(
                  const RoutineCompletionsCompanion(
                    routineName: Value('Upper body and core, the long version'),
                    rating: Value(5),
                  ),
                );
            return route;
          }, clock: FakeClock(dayNow));
      await open(Routes.toolsCalendar);
      await _shot(tester, '178e-calendar-long-$th');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await open(Routes.home);
      await _shot(tester, '180g-home-long-$th');
    });

    // Sprint 9, Z4: running items on top of the three lists (boards 184 to
    // 186) and the order in a running routine (194, 195).
    for (final (ads, banner) in [('ads-off', null), ('ads', 56)]) {
      testWidgets('running items $ads ($th)', skip: skip != null, (
        tester,
      ) async {
        for (final (name, route) in [
          ('184-exercises-running', Routes.exercises),
          ('185-cardio-running', Routes.cardio),
          ('186-routines-running', Routes.routines),
        ]) {
          await _open(
            tester,
            SampleProfile.runningItems,
            theme,
            (_) async => route,
            clock: FakeClock(runningNow),
            banner: banner,
          );
          await _shot(tester, '$name-$ads-$th');
          if (route == Routes.exercises && banner == null) {
            await tester.enterText(find.byType(TextField), 'pull');
            await _shot(tester, '184b-exercises-running-search-$th');
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        }
      });

      for (final (profile, name) in [
        (SampleProfile.runOrderFirst, '194-run-order-first'),
        (SampleProfile.runOrderLater, '195-run-order-later'),
        (SampleProfile.runOrderSuperset, '195b-run-order-superset'),
      ]) {
        testWidgets(
          'run order $ads ${profile.name} ($th)',
          skip: skip != null,
          (tester) async {
            await _open(
              tester,
              profile,
              theme,
              (_) async => Routes.routineRun,
              clock: FakeClock(runOrderNow),
              banner: banner,
            );
            await _shot(tester, '$name-$ads-$th');
            await tester.drag(
              find.byType(ListView).last,
              const Offset(0, -900),
            );
            await _shot(tester, '$name-end-$ads-$th');
            if (profile != SampleProfile.runOrderLater || banner != null) {
              return;
            }
            // Board 38's subtitle follows the page (ROUT-19): "4 of 7".
            await tester.drag(find.byType(ListView).last, const Offset(0, 900));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Landmine 180'));
            await tester.pump(const Duration(milliseconds: 400));
            await _shot(tester, '195c-run-order-log-$th');
          },
        );
      }
    }

    // A stopwatch before its first set (LIVE-3): the app opens on it.
    testWidgets('running items hold ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.runningHold,
        theme,
        (_) async => Routes.exercises,
        clock: FakeClock(runningNow),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Navigator).first),
      );
      container.read(routerProvider).go(Routes.exercises);
      await _shot(tester, '184c-exercises-running-hold-$th');
      container.read(holdProvider.notifier).discard();
      await tester.pump();
    });

    // Sprint 9, Z2: the Finished Routine page (boards 172 to 174).
    for (final (ads, banner) in [('ads-off', null), ('ads', 56)]) {
      testWidgets('finished routine $ads ($th)', skip: skip != null, (
        tester,
      ) async {
        Future<void> open(SampleProfile profile) => _open(
          tester,
          profile,
          theme,
          (db) async => Routes.finishedRoutine(await _latestCompletionId(db)),
          clock: FakeClock(coreDayNow),
          banner: banner,
        );
        Future<void> close() async {
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        }

        await open(SampleProfile.coreRated);
        await _shot(tester, '172-finished-$ads-$th');
        await tester.tap(find.bySemanticsLabel(Strings.editRating));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(TextField));
        await _shot(tester, '174-finished-edit-$ads-$th');
        if (banner == null) {
          tester.view.viewInsets = const FakeViewPadding(bottom: 300 * _scale);
          await _shot(tester, '174b-finished-keyboard-$th');
          tester.view.viewInsets = FakeViewPadding.zero;
          await tester.tap(find.text(Strings.clearRating));
          await _shot(tester, '174c-finished-cleared-$th');
          await tester.tap(find.text(Strings.cancel));
          await _shot(tester, '174d-finished-discard-$th');
          await tester.tap(find.text(Strings.discard));
          await tester.pumpAndSettle();
          await tester.drag(
            find.byType(CustomScrollView).last,
            const Offset(0, -900),
          );
          await _shot(tester, '172b-finished-end-$th');
        }
        await close();
        await open(SampleProfile.coreUnrated);
        await _shot(tester, '173-finished-unrated-$ads-$th');
        if (banner != null) return;
        await close();
        await open(SampleProfile.coreNoteOnly);
        await _shot(tester, '173b-finished-note-only-$th');
      });
    }

    // Sprint 8, Y3: unusual-value warnings (boards 114 to 119, profile
    // `unusual`, sprint 8 appendix 2).
    Future<void> typeValue(WidgetTester tester, Pattern label, String v) async {
      await tester.tap(find.bySemanticsLabel(label));
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, v);
      await tester.tap(find.text(Strings.save));
      await settle(tester);
    }

    final weightValue = RegExp(r'^Weight.*Tap to type');

    testWidgets('warn log weight ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.unusual,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
        banner: 56,
      );
      await typeValue(tester, weightValue, '620');
      await _shot(tester, '114-warn-weight-high-$th');
      await typeValue(tester, weightValue, '6');
      await _shot(tester, '116-warn-weight-low-$th');
      await typeValue(tester, weightValue, '100');
      await _shot(tester, '114b-warn-cleared-100-$th');
    });

    testWidgets('warn log reps ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.unusual,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, 'Push-Up')),
        banner: 56,
      );
      await typeValue(tester, RegExp(r'^Reps \d+\. Tap'), '80');
      await _shot(tester, '115-warn-reps-$th');
    });

    testWidgets('warn cardio duration ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.unusual,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, 'Treadmill')),
        banner: 56,
      );
      await tester.tap(
        find.bySemanticsLabel(
          RegExp('^${Strings.fieldDuration} .*Tap to type'),
        ),
      );
      await settle(tester);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(fields.evaluate().length - 2), '180');
      await tester.enterText(fields.last, '00');
      await tester.tap(find.text(Strings.save));
      await settle(tester);
      await _shot(tester, '117a-cardio-180-before-finish-$th');
      await tester.tap(find.text(Strings.finishSession));
      await settle(tester);
      await _shot(tester, '117-warn-cardio-duration-$th');
    });

    testWidgets('warn body weight ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.unusual,
        theme,
        (_) async => Routes.toolsWeight,
        banner: 56,
      );
      await typeValue(tester, weightValue, '715');
      await _shot(tester, '118-warn-body-weight-$th');
    });

    testWidgets('warn edit session ($th)', skip: skip != null, (tester) async {
      await _open(tester, SampleProfile.unusual, theme, (db) async {
        final bench = await _exerciseId(db, 'Bench Press');
        final newest =
            await (db.select(db.entries)
                  ..where((e) => e.exerciseId.equals(bench))
                  ..where((e) => e.finishedAt.isNotNull())
                  ..orderBy([(e) => OrderingTerm.desc(e.performedAt)])
                  ..limit(1))
                .getSingle();
        return Routes.editEntry(newest.id);
      });
      await tester.enterText(
        find.bySemanticsLabel(Strings.weightForSet(3)),
        '600',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      await _shot(tester, '119-warn-edit-session-$th');
    });

    // Sprint 8, Y4: timed exercises, Count and Use weight (boards 133 to
    // 137, 145 to 150; profile `timed`).
    Future<void> openTimed(WidgetTester tester, String name) => _open(
      tester,
      SampleProfile.timed,
      theme,
      (db) async => Routes.exercise(await _exerciseId(db, name)),
      banner: 56,
    );

    // Sprint 8, Y6: cardio intervals (boards 155 to 163; the interval
    // profiles, on their own Clock, Thu 3 Dec 2026, 19:45).
    Future<AppDatabase> openIntervals(
      WidgetTester tester,
      SampleProfile profile,
      Future<String> Function(AppDatabase db) location,
    ) => _open(
      tester,
      profile,
      theme,
      location,
      banner: 56,
      clock: FakeClock(intervalsNow),
    );
    Future<String> stairs(AppDatabase db) async =>
        Routes.exercise(await _exerciseId(db, 'Stairmaster'));
    Future<void> typeWholeSession(WidgetTester tester) async {
      final fields = find.descendant(
        of: find.byType(AppBottomSheet),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), '142');
      await tester.enterText(fields.at(1), '38');
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
    }

    testWidgets('intervals log ($th)', skip: skip != null, (tester) async {
      await openIntervals(tester, SampleProfile.intervalsEmpty, stairs);
      await _shot(tester, '155-intervals-empty-$th');
    });

    testWidgets('intervals one ($th)', skip: skip != null, (tester) async {
      await openIntervals(tester, SampleProfile.intervalsOne, stairs);
      await _shot(tester, '156-intervals-one-$th');
      await tester.tap(find.bySemanticsLabel(Strings.editInterval(1)));
      await settle(tester);
      await _shot(tester, '156b-intervals-editing-$th');
    });

    testWidgets('intervals three and sheet ($th)', skip: skip != null, (
      tester,
    ) async {
      await openIntervals(tester, SampleProfile.intervalsThree, stairs);
      await _shot(tester, '157-intervals-three-$th');
      await tester.tap(find.text(Strings.finishSession));
      await settle(tester);
      await typeWholeSession(tester);
      await _shot(tester, '158-whole-session-$th');
    });

    testWidgets('intervals unusual total ($th)', skip: skip != null, (
      tester,
    ) async {
      await openIntervals(tester, SampleProfile.intervalsLong, stairs);
      await tester.tap(find.text(Strings.finishSession));
      await settle(tester);
      await typeWholeSession(tester);
      await _shot(tester, '159-whole-session-warning-$th');
    });

    testWidgets('intervals history and edit ($th)', skip: skip != null, (
      tester,
    ) async {
      await openIntervals(tester, SampleProfile.intervalsHistory, stairs);
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      await _shot(tester, '160-intervals-history-$th');
      await tester.tap(find.bySemanticsLabel(Strings.intervalsRowLabel(3)));
      await settle(tester);
      await _shot(tester, '161-intervals-history-open-$th');
      await tester.tap(find.text(Strings.tabGraph));
      await settle(tester);
      await _shot(tester, '161b-intervals-graph-$th');
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.editSession).first);
      await settle(tester);
      await _shot(tester, '162-intervals-edit-$th');
    });

    testWidgets('intervals custom field scope ($th)', skip: skip != null, (
      tester,
    ) async {
      await openIntervals(
        tester,
        SampleProfile.intervalsHistory,
        (db) async => Routes.editCardio(await _exerciseId(db, 'Stairmaster')),
      );
      await tester.tap(
        find.bySemanticsLabel(Strings.editCustomField('Floors')),
      );
      await settle(tester);
      await _shot(tester, '163-custom-field-scope-$th');
    });

    // Sprint 8, Y7: supersets (boards 164 to 169; the superset profiles).
    Future<String> supersetLog(
      AppDatabase db,
      List<String> names,
      String at,
    ) async {
      final ids = [for (final n in names) await _exerciseId(db, n)];
      return Routes.supersetLog(ids, at: await _exerciseId(db, at));
    }

    for (final (name, profile, routine) in [
      ('164-superset-edit', SampleProfile.supersetEdit, 'Upper day'),
      ('169-superset-edit-none', SampleProfile.supersetEditNone, 'Upper day'),
      ('164b-superset-four', SampleProfile.supersetFour, 'Full body'),
    ]) {
      testWidgets('superset $name ($th)', skip: skip != null, (tester) async {
        await _open(
          tester,
          profile,
          theme,
          (db) async => Routes.editRoutine(await _routineId(db, routine)),
          banner: 56,
        );
        await _shot(tester, '$name-$th');
      });
    }

    testWidgets('superset run and log ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.supersetRun,
        theme,
        (_) async => Routes.routineRun,
        banner: 56,
      );
      await _shot(tester, '165-superset-run-$th');
      await tester.tap(find.text('Pull-Up'));
      await settle(tester);
      await _shot(tester, '166-superset-log-pull-up-$th');
    });

    testWidgets('superset rest ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.supersetRest,
        theme,
        (db) => supersetLog(db, ['Bench Press', 'Pull-Up'], 'Bench Press'),
        banner: 56,
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      await tester.tap(find.bySemanticsLabel(Strings.startRestTimer));
      await tester.pump();
      container.read(restTimerProvider.notifier).setRemaining(72);
      await tester.pump(const Duration(milliseconds: 300));
      await _frame(tester, '167-superset-rest-$th');
      container.read(restTimerProvider.notifier).reset();
      await tester.pump();
    });

    testWidgets('superset history ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.supersetHistory,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
        banner: 56,
        clock: FakeClock(intervalsNow),
      );
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      await _shot(tester, '168-superset-history-$th');
    });

    testWidgets('superset timed member ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.supersetTimed,
        theme,
        (db) => supersetLog(db, ['Pull-Up', 'Plank'], 'Plank'),
        banner: 56,
      );
      await _shot(tester, '166b-superset-timed-$th');
    });

    testWidgets('timed log plank ($th)', skip: skip != null, (tester) async {
      await openTimed(tester, 'Plank');
      await _shot(tester, '133-timed-plank-$th');
      await tester.tap(
        find.bySemanticsLabel(Strings.typeValue('${Strings.fieldTime} 1:00')),
      );
      keyboard(tester);
      await settle(tester);
      await _shot(tester, '137-timed-dialog-$th');
      tester.view.resetViewInsets();
      await tester.tap(find.text(Strings.cancel));
      await settle(tester);
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      await _shot(tester, '08s8-timed-history-$th');
      await tester.tap(find.text(Strings.tabGraph));
      await settle(tester);
      await _shot(tester, '09s8-timed-graph-$th');
    });

    // Sprint 8, Y5: the stopwatch (boards 135, 139 to 144), started with
    // the play button and held to the board's time on a moving clock.
    // [seconds] below 0 stay in the lead-in: -3 is "3" (TIME-15).
    Future<FakeClock> holdFor(
      WidgetTester tester,
      String name,
      int seconds, {
      bool stop = false,
    }) async {
      final clock = FakeClock(sampleNow);
      await _open(
        tester,
        SampleProfile.timed,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, name)),
        banner: 56,
        clock: clock,
      );
      await tester.tap(find.bySemanticsLabel(Strings.startStopwatch));
      await settle(tester);
      for (var i = -3; i < seconds; i++) {
        clock.advance(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
      if (stop) await tester.tap(find.bySemanticsLabel(Strings.stop));
      await settle(tester);
      return clock;
    }

    /// Ends the hold, so no timer is left pending.
    void endHold(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    ).read(holdProvider.notifier).discard();

    // Sprint 9, Z5: the 3 second lead-in (boards 181 to 183). With reduced
    // motion the ring stands where the boards draw it (full at 3, a third
    // at 1); gliding, `_shot` would settle it on the next number's place.
    void stepRing(WidgetTester tester) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    for (final (board, name, at) in const [
      ('181-lead-in-3', 'Plank', -3),
      ('182-lead-in-1', 'Plank', -1),
      ('181n-lead-in-no-target', 'Dead Hang', -2),
      ('181w-lead-in-weighted', 'Weighted Plank', -3),
    ]) {
      testWidgets('lead-in $board ($th)', skip: skip != null, (tester) async {
        stepRing(tester);
        await holdFor(tester, name, at);
        await _shot(tester, '$board-$th');
        endHold(tester);
        await settle(tester);
      });
    }

    testWidgets('lead-in glide ($th)', skip: skip != null, (tester) async {
      final clock = await holdFor(tester, 'Plank', -3);
      clock.advance(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 500));
      await _frame(tester, '181g-lead-in-gliding-$th');
      endHold(tester);
      await settle(tester);
    });

    for (final (board, name) in const [
      ('183-lead-in-minimized', 'Weighted Plank'),
      ('183n-lead-in-minimized-no-target', 'Dead Hang'),
    ]) {
      testWidgets('lead-in $board ($th)', skip: skip != null, (tester) async {
        await holdFor(tester, name, -3);
        await tester.tap(find.bySemanticsLabel(Strings.minimize));
        await settle(tester);
        await _shot(tester, '$board-$th');
        endHold(tester);
        await settle(tester);
      });
    }

    testWidgets('stopwatch running ($th)', skip: skip != null, (tester) async {
      await holdFor(tester, 'Plank', 32);
      await _shot(tester, '139-stopwatch-running-$th');
      await tester.tap(find.bySemanticsLabel(Strings.minimize));
      await settle(tester);
      await _shot(tester, '135p-timed-running-plank-$th');
      endHold(tester);
      await settle(tester);
    });

    testWidgets('stopwatch weighted ($th)', skip: skip != null, (tester) async {
      await holdFor(tester, 'Weighted Plank', 32);
      await tester.tap(find.bySemanticsLabel(Strings.minimize));
      await settle(tester);
      await _shot(tester, '135-timed-weighted-running-$th');
      endHold(tester);
      await settle(tester);
    });

    testWidgets('stopwatch overtime ($th)', skip: skip != null, (tester) async {
      await holdFor(tester, 'Weighted Plank', 62);
      await _shot(tester, '140-stopwatch-overtime-$th');
      endHold(tester);
      await settle(tester);
    });

    for (final (board, seconds) in const [
      ('141-result-near', 62),
      ('142-result-long', 67),
      ('143-result-early', 28),
    ]) {
      testWidgets('stopwatch $board ($th)', skip: skip != null, (tester) async {
        await holdFor(tester, 'Plank', seconds, stop: true);
        await _shot(tester, '$board-$th');
        endHold(tester);
        await settle(tester);
      });
    }

    testWidgets('stopwatch no target ($th)', skip: skip != null, (
      tester,
    ) async {
      final clock = await holdFor(tester, 'Dead Hang', 32);
      await _shot(tester, '144-stopwatch-no-target-$th');
      for (var i = 0; i < 9; i++) {
        clock.advance(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.tap(find.bySemanticsLabel(Strings.stop));
      await settle(tester);
      await _shot(tester, '144r-result-no-target-$th');
      endHold(tester);
      await settle(tester);
    });

    // Board 136 is drawn with a hold on and no target: the card counts up
    // under "No target" (review round after Y5).
    testWidgets('stopwatch no target minimized ($th)', skip: skip != null, (
      tester,
    ) async {
      await holdFor(tester, 'Dead Hang', 32);
      await tester.tap(find.bySemanticsLabel(Strings.minimize));
      await settle(tester);
      await _shot(tester, '136r-timed-no-target-running-$th');
      endHold(tester);
      await settle(tester);
    });

    testWidgets('timed log weighted ($th)', skip: skip != null, (tester) async {
      await openTimed(tester, 'Weighted Plank');
      await _shot(tester, '134-timed-weighted-$th');
    });

    testWidgets('timed log no target ($th)', skip: skip != null, (
      tester,
    ) async {
      await openTimed(tester, 'Dead Hang');
      await _shot(tester, '136-timed-no-target-$th');
    });

    testWidgets('new exercise count ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.timed,
        theme,
        (_) async => Routes.exercises,
      );
      await tester.tap(find.byTooltip(Strings.newExercise));
      await settle(tester);
      await _shot(tester, '145-new-exercise-count-$th');
      await tester.tap(find.text(Strings.countTime));
      await settle(tester);
      await tester.tap(find.byType(AppSwitch));
      await settle(tester);
      await _shot(tester, '146-new-exercise-time-$th');
    });

    testWidgets('edit exercise count ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.timed,
        theme,
        (db) async => Routes.editExercise(await _exerciseId(db, 'Bench Press')),
      );
      await _shot(tester, '147-edit-weighted-$th');
    });

    testWidgets('edit exercise weight on ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.timed,
        theme,
        (db) async => Routes.editExercise(await _exerciseId(db, 'Push-Up')),
      );
      await _shot(tester, '148-edit-bodyweight-$th');
      await tester.tap(find.byType(AppSwitch));
      await settle(tester);
      await _shot(tester, '149-edit-bodyweight-on-$th');
      // TIME-3: History keeps "8 reps"; the Graph shows the early sessions
      // at 0.
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      await _shot(tester, '08s8b-weight-on-history-$th');
      await tester.tap(find.text(Strings.tabGraph));
      await settle(tester);
      await _shot(tester, '09s8b-weight-on-graph-$th');
    });

    testWidgets('edit exercise timed ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.timed,
        theme,
        (db) async =>
            Routes.editExercise(await _exerciseId(db, 'Weighted Plank')),
      );
      await _shot(tester, '150-edit-time-weighted-$th');
    });

    testWidgets('home, unfinished sheet, discard ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(tester, SampleProfile.base, theme, (_) async => Routes.home);
      await _shot(tester, '01-home-$th');
      await tester.tap(find.text(Strings.draftBannerTitle('Bench Press')));
      await _shot(tester, '14-unfinished-$th');
      await tester.tap(find.text(Strings.discard));
      await _shot(tester, '14b-discard-$th');
    });

    testWidgets('home first run ($th)', skip: skip != null, (tester) async {
      await _open(tester, SampleProfile.empty, theme, (_) async => Routes.home);
      await _shot(tester, '15-home-empty-$th');
    });

    testWidgets('tools, history all, calendar ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(tester, SampleProfile.base, theme, (_) async => Routes.tools);
      await _shot(tester, '06-tools-$th');
      await tester.tap(find.text('All exercises'));
      await settle(tester);
      await _shot(tester, '11-historyall-$th');
      await tester.tap(find.bySemanticsLabel(Strings.backToTools));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Workout days'));
      await settle(tester);
      await _shot(tester, '10-calendar-$th');
    });

    testWidgets('weight tabs ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.toolsWeight,
      );
      await _shot(tester, '12-weight-log-$th');
      await tester.tap(find.text(Strings.tabHistory));
      await _shot(tester, '12b-weight-history-$th');
      await tester.tap(find.text(Strings.tabGraph));
      await _shot(tester, '12c-weight-graph-$th');
    });

    // Sprint 9, Z7: the line graph (boards 190 and 191).
    for (final banner in const [56, null]) {
      final ads = banner == null ? 'noads' : 'ads';
      testWidgets('weight line $ads ($th)', skip: skip != null, (tester) async {
        Future<void> open(
          SampleProfile profile, {
          WeightUnit unit = WeightUnit.kg,
        }) async {
          await _open(
            tester,
            profile,
            theme,
            (db) async {
              if (unit != WeightUnit.kg) {
                await DriftSettingsRepository(db).setWeightUnit(unit);
              }
              return Routes.toolsWeight;
            },
            clock: FakeClock(weightNow),
            banner: banner,
          );
          await tester.tap(find.text(Strings.tabGraph));
          await tester.pumpAndSettle();
        }

        Future<void> close() async {
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        }

        Future<void> tap(Finder f) async {
          await tester.ensureVisible(f);
          await tester.pumpAndSettle();
          await tester.tap(f);
          await tester.pumpAndSettle();
        }

        /// Taps the chart at [x] of its time axis.
        Future<void> tapChart(double x) async {
          final box = tester.getRect(find.byType(LineChart));
          await tester.tapAt(
            Offset(box.left + 38 + (box.width - 52) * x, box.center.dy),
          );
          await tester.pumpAndSettle();
        }

        await open(SampleProfile.weightGraph);
        // 14 Nov, 52 days after 23 Sep.
        await tapChart(52 / 91);
        await _shot(tester, '190-weight-3m-$ads-$th');
        await tap(find.text('1Y'));
        await _shot(tester, '191-weight-1y-$ads-$th');
        if (banner != null) return;
        await tapChart(1);
        await _shot(tester, '191a-weight-1y-tapped-$th');
        await tap(find.text('1M'));
        await _shot(tester, '190a-weight-1m-$th');
        await tapChart(0);
        await _shot(tester, '190b-weight-1m-first-$th');
        await tap(find.text('6M'));
        await tapChart(0.8);
        await _shot(tester, '191b-weight-6m-tapped-$th');
        await tap(find.text('All'));
        await _shot(tester, '191c-weight-all-$th');
        // One entry of Body fat: no trend.
        await tap(find.text('Body fat'));
        await _shot(tester, '190c-weight-needs-two-$th');
        await close();

        await open(SampleProfile.weightYears);
        await tap(find.text('All'));
        await _shot(tester, '191d-weight-years-$th');
        await tapChart(0.4);
        await _shot(tester, '191e-weight-years-tapped-$th');
        await tap(find.text('1Y'));
        await _shot(tester, '191f-weight-years-1y-$th');
        await tap(find.text('Body fat'));
        await tap(find.text('1M'));
        await _shot(tester, '190d-weight-one-entry-$th');
        await tap(find.text('Biceps (in)'));
        await _shot(tester, '190e-weight-range-empty-$th');
        await close();

        await open(SampleProfile.weightGraph, unit: WeightUnit.lb);
        await _shot(tester, '190f-weight-3m-lb-$th');
      });
    }

    // Sprint 9, Z6: the measurement cards (boards 187 to 189 and 192;
    // Wed 23 Dec 2026, 20:20), with the sample ad as drawn and without.
    for (final banner in const [56, null]) {
      final ads = banner == null ? 'noads' : 'ads';
      testWidgets('weight cards $ads ($th)', skip: skip != null, (
        tester,
      ) async {
        Future<void> open(SampleProfile profile) => _open(
          tester,
          profile,
          theme,
          (_) async => Routes.toolsWeight,
          clock: FakeClock(weightNow),
          banner: banner,
        );
        Future<void> close() async {
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        }

        Future<void> tapShown(Finder f) async {
          await tester.ensureVisible(f);
          await tester.pumpAndSettle();
          await tester.tap(f);
          await tester.pumpAndSettle();
        }

        Future<void> toTop() async {
          await tester.drag(find.byType(ListView).last, const Offset(0, 900));
          await tester.pumpAndSettle();
        }

        Future<void> toEnd() async {
          await tester.drag(find.byType(ListView).last, const Offset(0, -900));
          await tester.pumpAndSettle();
        }

        Future<void> typed(String name, String value) async {
          await tapShown(find.bySemanticsLabel(RegExp('^$name.*Tap to type')));
          await tester.enterText(find.byType(TextField).last, value);
          await tester.tap(find.text(Strings.save));
          await settle(tester);
        }

        await open(SampleProfile.weightFirst);
        await _shot(tester, '192-weight-first-$ads-$th');
        await tapShown(find.text(Strings.addMeasurementChip('Body fat')));
        await _shot(tester, '192b-weight-two-$ads-$th');
        await close();

        await open(SampleProfile.weightCards);
        await _shot(tester, '188a-weight-opens-$ads-$th');
        await typed('Body fat', '20.5');
        await typed('Muscle mass', '42.3');
        await toTop();
        await _shot(tester, '188-weight-four-$ads-$th');
        await toEnd();
        await _shot(tester, '188b-weight-four-end-$ads-$th');
        await tapShown(
          find.bySemanticsLabel(Strings.removeMeasurement('Muscle mass')),
        );
        await tapShown(find.text(Strings.addMeasurementChip('Muscle mass')));
        await tapShown(
          find.bySemanticsLabel(Strings.removeMeasurement('Waist')),
        );
        await toTop();
        await _shot(tester, '187-weight-three-$ads-$th');
        if (banner != null) return;

        await tapShown(
          find.text(Strings.addMeasurementChip(Strings.customMeasurement)),
        );
        final fields = find.descendant(
          of: find.byType(AppDialog),
          matching: find.byType(TextField),
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 300 * _scale);
        await _shot(tester, '189a-weight-custom-empty-$th');
        await tester.enterText(fields.at(0), 'Body fat');
        await tester.enterText(fields.at(1), '%');
        await tester.tap(find.text(Strings.add));
        await _shot(tester, '189b-weight-custom-added-$th');
        await tester.enterText(fields.at(0), 'Biceps');
        await tester.enterText(fields.at(1), 'cm');
        await _shot(tester, '189-weight-custom-$th');
        await tester.tap(find.text(Strings.add));
        await tester.pumpAndSettle();
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        await tapShown(
          find.text(Strings.addMeasurementChip(Strings.customMeasurement)),
        );
        await tester.enterText(
          fields.at(0),
          'Left upper arm, flexed, after training',
        );
        await tester.enterText(fields.at(1), 'cm');
        await tester.tap(find.text(Strings.add));
        await tester.pumpAndSettle();
        // Not wireframed: five cards, a long custom name, and its chip.
        await toTop();
        await _shot(tester, '189c-weight-long-name-$th');
        await tapShown(find.bySemanticsLabel(RegExp('^Remove Left upper arm')));
        await toEnd();
        await _shot(tester, '189d-weight-long-chip-$th');
        await close();

        await open(SampleProfile.weightCustom);
        await _shot(tester, '188c-weight-five-$th');
        // Board 118 on the new layout.
        await typed('Weight', '715');
        await toTop();
        await _shot(tester, '118b-warn-five-$th');
      });
    }

    testWidgets('weight cards lb ($th)', skip: skip != null, (tester) async {
      await _open(tester, SampleProfile.weightCards, theme, (db) async {
        await DriftSettingsRepository(db).setWeightUnit(WeightUnit.lb);
        return Routes.toolsWeight;
      }, clock: FakeClock(weightNow));
      await _shot(tester, '188f-weight-four-lb-$th');
    });

    testWidgets('edit weight cards ($th)', skip: skip != null, (tester) async {
      await _open(tester, SampleProfile.weightCustom, theme, (db) async {
        final all = await (db.select(
          db.bodyMeasurements,
        )..orderBy([(m) => OrderingTerm.desc(m.measuredAt)])).get();
        return Routes.editMeasurement(all.first.id);
      }, clock: FakeClock(weightNow));
      await _shot(tester, '12f-editentry-cards-$th');
      await tester.tap(find.text(Strings.addMeasurementChip('Waist')));
      await _shot(tester, '12g-editentry-added-$th');
    });

    testWidgets('edit weight entry, discard ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(tester, SampleProfile.base, theme, (db) async {
        final latest =
            await (db.select(db.bodyMeasurements)
                  ..orderBy([(m) => OrderingTerm.desc(m.measuredAt)])
                  ..limit(1))
                .getSingle();
        return Routes.editMeasurement(latest.id);
      });
      await _shot(tester, '12d-editentry-$th');
      // DISC-1: a change, then the X.
      await tester.tap(
        find.bySemanticsLabel(Strings.increaseField('Body fat')),
      );
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await _shot(tester, '12e-discard-$th');
    });

    testWidgets('tools empty states ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.empty,
        theme,
        (_) async => Routes.toolsHistory,
      );
      await _shot(tester, '21-historyall-empty-$th');
      await tester.tap(find.bySemanticsLabel(Strings.backToTools));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Workout days'));
      await settle(tester);
      await _shot(tester, '22-calendar-empty-$th');
      await tester.tap(find.bySemanticsLabel(Strings.backToTools));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Body stats'));
      await settle(tester);
      await tester.tap(find.text(Strings.tabHistory));
      await _shot(tester, '23-weight-empty-$th');
      await tester.tap(find.text(Strings.tabGraph));
      await _shot(tester, '23b-weight-graph-empty-$th');
    });

    testWidgets('import / export ($th)', skip: skip != null, (tester) async {
      await _open(tester, SampleProfile.base, theme, (_) async => Routes.tools);
      await tester.tap(find.text('Last exported 3 weeks ago'));
      await _shot(tester, '24-importexport-$th');
      await tester.tap(find.bySemanticsLabel(Strings.a11yClose));
      await tester.pumpAndSettle();
      // WIREFRAME_SAMPLE_DATA profile `import`: stubbed preview counts.
      const plan = ImportPlan(
        categories: [],
        exercises: [],
        entries: [],
        measurements: [],
        exerciseCount: (total: 104, fresh: 104),
        categoryCount: (total: 8, fresh: 8),
        entryCount: (total: 2545, fresh: 2545),
        setCount: (total: 11294, fresh: 11294),
        measurementCount: (total: 3, fresh: 3),
        renamed: [],
      );
      unawaited(
        showDialog<void>(
          context: tester.element(find.byType(Scaffold).first),
          builder: (_) => const ImportExportDialog(initialPlan: plan),
        ),
      );
      await _shot(tester, '24b-import-preview-$th');
      await tester.tap(find.bySemanticsLabel(Strings.a11yClose));
      await tester.pumpAndSettle();
      // A version 3 file (T5): the rows that show only when present.
      const v3Plan = ImportPlan(
        categories: [],
        exercises: [],
        entries: [],
        measurements: [],
        exerciseCount: (total: 106, fresh: 106),
        categoryCount: (total: 8, fresh: 8),
        entryCount: (total: 2545, fresh: 2545),
        setCount: (total: 11294, fresh: 11294),
        cardioCount: (total: 12, fresh: 12),
        measurementCount: (total: 3, fresh: 3),
        routineCount: (total: 4, fresh: 4),
        completionCount: (total: 9, fresh: 9),
        renamed: [],
      );
      unawaited(
        showDialog<void>(
          context: tester.element(find.byType(Scaffold).first),
          builder: (_) => const ImportExportDialog(initialPlan: v3Plan),
        ),
      );
      await _shot(tester, '24c-import-preview-v3-$th');
    });

    testWidgets('routines 31 to 38 ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.routineRun,
        theme,
        (_) async => Routes.routines,
      );
      await _shot(tester, '31-routines-$th');
      await tester.tap(find.text('Push day'));
      await settle(tester);
      await _shot(tester, '34-run-$th');
      await tester.tap(
        find.bySemanticsLabel(Strings.swapNamed('Rope Pushdown')),
      );
      await settle(tester);
      await _shot(tester, '35-swap-$th');
      await tester.tap(find.text(Strings.cancel));
      await settle(tester);
      await tester.tap(find.text(Strings.finishWorkout));
      await settle(tester);
      await _shot(tester, '34b-finish-$th');
      // Sprint 7 (RUN-13, RUN-14): the pencil reopens Incline Press (Bench Press has a draft, Q78a).
      await tester.tap(find.text(Strings.keepTraining));
      await settle(tester);
      await tester.tap(
        find.bySemanticsLabel(Strings.reopenNamed('Incline Press')),
      );
      await settle(tester);
      await _shot(tester, '34c-reopened-log-$th');
      await tester.tap(find.bySemanticsLabel(Strings.backToRoutine));
      await settle(tester);
      await _shot(tester, '34d-reopened-run-$th');
    });

    testWidgets('routines: home, empty ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.routineRun,
        theme,
        (_) async => Routes.home,
      );
      await _shot(tester, '36-home-routine-$th');
    });

    testWidgets('sprint 3: home with no routine ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.plainHome,
        theme,
        (_) async => Routes.home,
      );
      await _shot(tester, '53-home-noroutine-$th');
    });

    testWidgets('sprint 3: fresh run, discard ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.routineFresh,
        theme,
        (_) async => Routes.routineRun,
      );
      await _shot(tester, '43-run-fresh-$th');
      await tester.tap(find.text(Strings.discardWorkout));
      await settle(tester);
      await _shot(tester, '43b-discard-dialog-$th');
    });

    testWidgets('routines empty ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.empty,
        theme,
        (_) async => Routes.routines,
      );
      await _shot(tester, '32-routines-empty-$th');
    });

    testWidgets('routine, editor, picker ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (db) async => Routes.routine(await _routineId(db, 'Pull day')),
      );
      await _shot(tester, '37-routine-$th');
    });

    testWidgets('routine editor, picker ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (db) async => Routes.editRoutine(await _routineId(db, 'Push day')),
      );
      await _shot(tester, '33-editroutine-$th');
      // Under the bottom bar since the link gaps (Y7).
      await tester.ensureVisible(find.text(Strings.addExercises));
      await settle(tester);
      await tester.tap(find.text(Strings.addExercises));
      await settle(tester);
      await _shot(tester, '33c-picker-$th');
      // Wireframe 55: the Cardio chip, Stairmaster ticked.
      Finder inPicker(String text) => find.descendant(
        of: find.byType(ExercisePickerSheet),
        matching: find.text(text),
      );
      await tester.tap(inPicker(Strings.pickCardio));
      await tester.pumpAndSettle();
      await tester.tap(inPicker('Stairmaster'));
      await _shot(tester, '55-picker-cardio-$th');
      // Wireframe 56: All, Ab Machine ticked too.
      await tester.tap(inPicker(Strings.filterAll));
      await tester.pumpAndSettle();
      await tester.tap(inPicker('Ab Machine'));
      await _shot(tester, '56-picker-all-$th');
      await tester.dragUntilVisible(
        inPicker(Strings.pickCardio.toUpperCase()),
        find.descendant(
          of: find.byType(ExercisePickerSheet),
          matching: find.byType(ListView),
        ),
        const Offset(0, -200),
      );
      await _shot(tester, '56b-picker-all-cardio-$th');
      await tester.tap(find.text(Strings.cancel));
      await settle(tester);
      await tester.tap(find.text(Strings.deleteRoutine));
      await settle(tester);
      await _shot(tester, '33b-delete-$th');
      await tester.tap(find.text(Strings.cancel));
      await settle(tester);
      // DISC-1: a change, then the X.
      await tester.enterText(
        find.widgetWithText(TextField, 'Push day'),
        'Push day 2',
      );
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await _shot(tester, '33d-discard-$th');
    });

    testWidgets('new routine, discard ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.base,
        theme,
        (_) async => Routes.newRoutine,
      );
      // Q40: New routine asks too once something is typed.
      await tester.enterText(find.byType(TextField).first, 'Legs');
      await tester.tap(find.bySemanticsLabel(Strings.closeWithoutSaving));
      await _shot(tester, '33e-discard-new-$th');
    });

    testWidgets('log from a routine ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.routineLog,
        theme,
        (db) async =>
            Routes.exerciseInRun(await _exerciseId(db, 'Bench Press')),
      );
      await _shot(tester, '38-log-routine-$th');
      // LOG-2 (sprint 5): the title block opens the routine overview (34).
      await tester.tap(find.text(Strings.runPosition('Push day', 1, 5)));
      await settle(tester);
      await _shot(tester, '38b-log-routine-overview-$th');
    });

    testWidgets('cardio in a run ($th)', skip: skip != null, (tester) async {
      await _open(tester, SampleProfile.base, theme, (db) async {
        final r = TestRepos.over(db, FakeClock(sampleNow));
        final stairs = await _exerciseId(db, 'Stairmaster');
        final routine = await r.routines.create(
          name: 'Cardio day',
          exerciseIds: [await _exerciseId(db, 'Bench Press'), stairs],
        );
        await r.runs.start(
          routine.id,
          at: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 16, 30)),
        );
        return Routes.exerciseInRun(stairs);
      });
      await _shot(tester, '29f-cardio-run-$th');
    });

    testWidgets('log, note ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.log,
        theme,
        (db) async => Routes.exercise(await _exerciseId(db, 'Bench Press')),
      );
      // LOG-1 (sprint 5): the note sheet, then the button with its dot.
      await tester.tap(find.bySemanticsLabel(Strings.addNote));
      await settle(tester);
      await _shot(tester, '07c-log-notesheet-$th');
      await tester.enterText(find.byType(TextField), 'Felt strong today');
      await tester.pump();
      await _shot(tester, '07d-log-notesheet-typed-$th');
      await tester.tap(find.text(Strings.save));
      await settle(tester);
      await _shot(tester, '07e-log-note-$th');
    });

    // Sprint 9, Z5 (FIX-60): the highest line and 0 on the three sizes of
    // the chart, the first one scrolling: no dot is cut off or on a date.
    testWidgets('statistics switch chart limits ($th)', skip: skip != null, (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844) * _scale;
      tester.view.devicePixelRatio = _scale;
      addTearDown(tester.view.reset);
      Widget chart(LolliGeometry geometry, int n) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: LolliChart(
          geometry: geometry,
          fractions: [
            for (var i = 0; i < n; i++) const [1.0, 0.0, 0.5][i % 3],
          ],
          xLabels: [for (var i = 0; i < n; i++) '${10 + i % 20}/10'],
          yLabels: const ['0', '2', '4', '6', '8'],
          semanticLabel: '',
          emptyTitle: '',
          emptyMessage: '',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(
            theme == ModeSetting.dark ? Brightness.dark : Brightness.light,
          ),
          home: Scaffold(
            body: Column(
              children: [
                chart(LolliGeometry.graph, 40),
                chart(LolliGeometry.cardio, 6),
                chart(LolliGeometry.statistics, 6),
              ],
            ),
          ),
        ),
      );
      await _shot(tester, '193c-chart-limits-$th');
    });

    // Sprint 9, Z5: board 193, both options (FIX-59) and the dots' centres
    // on their values (FIX-60).
    testWidgets('statistics switch 193 ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.statisticsSwitch,
        theme,
        (_) async => Routes.toolsStatistics,
        clock: FakeClock(runningNow),
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -900));
      await _shot(tester, '193-statistics-switch-$th');
      await tester.tap(find.bySemanticsLabel(Strings.rankCategories));
      await settle(tester);
      await _shot(tester, '193b-statistics-switch-categories-$th');
    });

    testWidgets('sprint 3: statistics 39 ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.stats,
        theme,
        (_) async => Routes.toolsStatistics,
      );
      await _shot(tester, '39-statistics-3m-$th');
      Future<void> scrolled(String name) async {
        await tester.drag(find.byType(ListView).last, const Offset(0, -600));
        await tester.pumpAndSettle();
        await _shot(tester, name);
        await tester.drag(find.byType(ListView).last, const Offset(0, 600));
        await tester.pumpAndSettle();
      }

      await scrolled('39b-statistics-3m-bottom-$th');
      for (final (label, key) in [
        ('4 weeks', '4w'),
        ('12 months', '12m'),
        ('All time', 'all'),
      ]) {
        // The range chip (the streak card may read "4 weeks" too).
        await tester.ensureVisible(find.text(label).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).first);
        await settle(tester);
        await _shot(tester, '39-statistics-$key-$th');
      }
      // Below the screen at large text: scroll it into view first.
      await tester.ensureVisible(find.bySemanticsLabel(Strings.rankCategories));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(Strings.rankCategories));
      await settle(tester);
      await scrolled('39c-statistics-all-categories-$th');
      await tester.ensureVisible(find.text('4 weeks').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('4 weeks').first);
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.earlierPeriod));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(Strings.earlierPeriod));
      await settle(tester);
      await scrolled('39d-statistics-empty-window-$th');
    });

    testWidgets('sprint 3: statistics empty, tools ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.empty,
        theme,
        (_) async => Routes.toolsStatistics,
      );
      await _shot(tester, '39e-statistics-empty-$th');
      await tester.tap(find.bySemanticsLabel(Strings.backToTools));
      await settle(tester);
      await _shot(tester, '06c-tools-empty-$th');
    });

    testWidgets(
      'sprint 4: home with the streak sheet 40 ($th)',
      skip: skip != null,
      (tester) async {
        await _open(
          tester,
          SampleProfile.streak,
          theme,
          (_) async => Routes.home,
        );
        await _shot(tester, '40a-home-pill-$th');
        await tester.tap(find.text(Strings.streakPill(4)));
        await tester.pumpAndSettle();
        await _shot(tester, '40-home-streak-$th');
      },
    );

    // Sprint 5 (V3, FIX-39): the perfect streak (83) and its negative case.
    for (final (shot, profile, weeks) in [
      ('83-home-streak-perfect', SampleProfile.streakPerfect, 12),
      ('83b-home-streak-open', SampleProfile.streakPerfectOpen, 11),
    ]) {
      testWidgets('sprint 5: $shot ($th)', skip: skip != null, (tester) async {
        await _open(tester, profile, theme, (_) async => Routes.home);
        await tester.tap(find.text(Strings.streakPill(weeks)));
        if (weeks == 12) {
          // The perfect sheet's sparkles loop (ANIM-4) and never settle:
          // the end of the opening is the still state (83).
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 16));
          await tester.pump(const Duration(milliseconds: 900));
          await _frame(tester, '$shot-$th');
          // Storyboard 99: 1.2 and 2.4 s into the loop.
          for (final (ms, name) in const [(1200, '1200ms'), (1200, '2400ms')]) {
            await tester.pump(Duration(milliseconds: ms));
            await _frame(tester, '99-streak-loop-$name-$th');
          }
        } else {
          await _shot(tester, '$shot-$th');
        }
      });
    }

    // Sprint 4 hints (65 to 71), one profile per test.
    for (final (shot, profile, onLog) in [
      ('65-log-hint-firstset', SampleProfile.hintFirstSet, true),
      ('68-log-hint-date', SampleProfile.hintDate, true),
      ('66-home-hint-swipe', SampleProfile.hintSwipe, false),
      ('67-home-hint-streak', SampleProfile.hintStreak, false),
      ('69-home-hint-unfinished', SampleProfile.hintUnfinished, false),
      ('70-home-hint-backup', SampleProfile.hintBackup, false),
      ('71-home-hint-backup-old', SampleProfile.hintBackupOld, false),
    ]) {
      testWidgets('sprint 4: hint $shot ($th)', skip: skip != null, (
        tester,
      ) async {
        await _open(
          tester,
          profile,
          theme,
          (db) async => onLog
              ? Routes.exercise(await _exerciseId(db, 'Bench Press'))
              : Routes.home,
        );
        await _shot(tester, '$shot-$th');
      });
    }

    testWidgets('sprint 4: never exported 6, 24 ($th)', skip: skip != null, (
      tester,
    ) async {
      await _open(
        tester,
        SampleProfile.neverExported,
        theme,
        (_) async => Routes.tools,
      );
      await _shot(tester, '06b-tools-never-$th');
      await tester.tap(find.text(Strings.neverExported));
      await tester.pumpAndSettle();
      await _shot(tester, '24b-importexport-never-$th');
    });

    testWidgets('log empty ($th)', skip: skip != null, (tester) async {
      await _open(
        tester,
        SampleProfile.logEmpty,
        theme,
        (db) async =>
            Routes.exercise(await _exerciseId(db, 'Incline Dumbbell Press')),
      );
      await _shot(tester, '18-log-empty-$th');
    });
  }
}
