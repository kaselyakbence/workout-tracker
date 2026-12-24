import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/ads/ads_gateway.dart';
import 'package:workoutlog/app/app.dart';
import 'package:workoutlog/app/providers.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/services/alert_sound.dart';
import 'package:workoutlog/app/services/app_icon_switcher.dart';
import 'package:workoutlog/app/services/backup_files.dart';
import 'package:workoutlog/app/services/link_opener.dart';
import 'package:workoutlog/app/services/screen_awake.dart';
import 'package:workoutlog/app/services/streak_reminders.dart';
import 'package:workoutlog/app/services/timer_notifications.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/providers.dart';
import 'package:workoutlog/features/settings/settings_screen.dart';

import 'fake_ads_gateway.dart';
import 'fake_alert_sound.dart';
import 'fake_app_icon_switcher.dart';
import 'fake_backup_files.dart';
import 'fake_clock.dart';
import 'fake_link_opener.dart';
import 'fake_screen_awake.dart';
import 'fake_streak_reminders.dart';
import 'fake_timer_notifier.dart';
import 'test_db.dart';

/// Pumps the full app over an in-memory database and a fake clock, and
/// returns its provider container so tests can read or change state.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  FakeClock? clock,
  AppDatabase? db,
  String? location,
  FakeAlertSound? sound,
  FakeBackupFiles? files,
  FakeTimerNotifier? notifier,
  String locale = 'en_GB',
  TimeZoneRules? zone,
  BackgroundRunner? runner,
  FakeLinkOpener? links,
  bool legalNotice = false,
  bool replayTutorial = false,
  FakeAdsGateway? ads,
  FakeAppIconSwitcher? icons,
  FakeStreakReminderNotifier? reminders,
  FakeSystemSettingsOpener? systemSettings,
  FakeScreenAwake? screenAwake,
  Brightness phone = Brightness.dark,
}) async {
  // The Mode defaults to System (THEME-2): a dark phone keeps the look
  // tests were written against; pass `phone:` to see System resolve.
  tester.platformDispatcher.platformBrightnessTestValue = phone;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  // Phone-sized viewport (the wireframe's 390 x 844) unless the test set
  // its own size; the framework default is 800 x 600.
  if (tester.view.physicalSize == const Size(2400, 1800)) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }
  final database = db ?? openTestDb();
  final container = ProviderContainer(
    overrides: [
      clockProvider.overrideWithValue(
        clock ?? FakeClock(DateTime(2026, 10, 12, 17)),
      ),
      appDatabaseProvider.overrideWithValue(database),
      appLocaleProvider.overrideWithValue(locale),
      if (zone != null) timeZoneRulesProvider.overrideWithValue(zone),
      alertSoundProvider.overrideWithValue(sound ?? FakeAlertSound()),
      backupFilesProvider.overrideWithValue(files ?? FakeBackupFiles()),
      // Backup work runs inline (isolates don't finish in fake async)
      // unless a test passes the real runner (see import_export_test).
      backgroundRunnerProvider.overrideWithValue(runner ?? _inline),
      timerNotifierProvider.overrideWithValue(notifier ?? FakeTimerNotifier()),
      linkOpenerProvider.overrideWithValue(links ?? FakeLinkOpener()),
      legalNoticeEnabledProvider.overrideWithValue(legalNotice),
      // Release builds have no Replay tutorial (FIX-47); tests run in debug.
      replayTutorialEnabledProvider.overrideWithValue(replayTutorial),
      adsGatewayProvider.overrideWithValue(ads ?? FakeAdsGateway()),
      appIconSwitcherProvider.overrideWithValue(icons ?? FakeAppIconSwitcher()),
      streakReminderNotifierProvider.overrideWithValue(
        reminders ?? FakeStreakReminderNotifier(),
      ),
      systemSettingsOpenerProvider.overrideWithValue(
        systemSettings ?? FakeSystemSettingsOpener(),
      ),
      screenAwakeProvider.overrideWithValue(screenAwake ?? FakeScreenAwake()),
      if (location != null) initialLocationProvider.overrideWithValue(location),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const WorkoutLogApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Runs real async work (database setup or reads) from a widget test.
///
/// Widget tests run in a fake-async zone where drift futures that need the
/// event loop never complete; `runAsync` escapes it.
Future<T> db<T>(WidgetTester tester, Future<T> Function() body) async =>
    (await tester.runAsync(body)) as T;

/// Lets in-app database work finish, then settles the UI. Use after a tap
/// or navigation that loads or writes data.
Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await tester.pumpAndSettle();
}

/// A tall phone viewport so long screens build every row without scrolling.
void useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 4500);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<T> _inline<T>(T Function() work) async => work();

/// The scrollable of a page's own list. On a main page the main pager's
/// horizontal [Scrollable] comes first, so `scrollUntilVisible` needs this.
Finder pageList() => find
    .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
    .first;

/// Scrolls the screen's list down until [f] is on screen; Settings is taller
/// than the viewport since its Appearance cards (THEME-7). Does nothing when
/// [f] is already visible. Downwards only: reveal rows in list order.
Future<void> reveal(WidgetTester tester, Finder f) async {
  if (f.hitTestable().evaluate().isNotEmpty) return;
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      f,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
}

/// Leaves the app and comes back to it, as after a night in the
/// background. Set the clock before.
Future<void> comeBack(WidgetTester tester) async {
  for (final s in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await settle(tester);
}
