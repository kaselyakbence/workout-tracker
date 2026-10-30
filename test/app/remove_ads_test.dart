import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/ads/ads_gateway.dart';
import 'package:workoutlog/app/app_drawer.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/repositories/drift_install_state_repository.dart';

import '../helpers/a11y.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'app_shell_test.dart' show inDrawer, openDrawer;

/// RM-1 to RM-3 (screens 85, 86): the menu's Remove ads switch.
void main() {
  Finder row() => find.ancestor(
    of: inDrawer(Strings.removeAds).hitTestable(),
    matching: find.byType(InkWell),
  );

  Future<String?> stored(WidgetTester tester, AppDatabase database) =>
      db(tester, () async {
        final r =
            await (database.select(database.settings)..where(
                  (s) =>
                      s.key.equals(DriftInstallStateRepository.adsRemovedKey),
                ))
                .getSingleOrNull();
        return r?.value;
      });

  testWidgets('off by default: "Remove ads", "Free while testing", a switch '
      'role, ads allowed', (tester) async {
    final container = await pumpApp(tester);
    await openDrawer(tester);
    expect(inDrawer(Strings.removeAds), findsOneWidget);
    expect(inDrawer(Strings.removeAdsSubtitle), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel(Strings.removeAds)),
      isSemantics(
        label: Strings.removeAds,
        hint: Strings.removeAdsSubtitle,
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
      ),
    );
    expect(container.read(adsAllowedProvider), isTrue);
  });

  testWidgets('tapping the row flips the switch, the copy and "ads allowed", '
      'stores it and keeps the menu open (RM-2, RM-3)', (tester) async {
    final database = openTestDb();
    final container = await pumpApp(tester, db: database);
    await openDrawer(tester);

    await tester.tap(row());
    await settle(tester);
    expect(inDrawer(Strings.adsOff), findsOneWidget);
    expect(inDrawer(Strings.adsOffSubtitle), findsOneWidget);
    expect(find.byType(AppDrawer), findsOneWidget, reason: 'menu stays open');
    expect(container.read(adsAllowedProvider), isFalse);
    expect(await stored(tester, database), 'true');
    expect(
      tester.getSemantics(find.bySemanticsLabel(Strings.removeAds)),
      isSemantics(isToggled: true, hasToggledState: true),
    );

    await tester.tap(
      find.ancestor(
        of: inDrawer(Strings.adsOff),
        matching: find.byType(InkWell),
      ),
    );
    await settle(tester);
    expect(inDrawer(Strings.removeAds), findsOneWidget);
    expect(container.read(adsAllowedProvider), isTrue);
    expect(await stored(tester, database), 'false');
  });

  testWidgets('a stored "on" is read at start (a restart keeps it, RM-3)', (
    tester,
  ) async {
    final database = openTestDb();
    await db(
      tester,
      () => DriftInstallStateRepository(database).setAdsRemoved(true),
    );
    final container = await pumpApp(tester, db: database);
    expect(container.read(adsAllowedProvider), isFalse);
    await openDrawer(tester);
    expect(inDrawer(Strings.adsOff), findsOneWidget);
  });

  testWidgets('the row meets the a11y guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);
    await openDrawer(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
    handle.dispose();
  });
}
