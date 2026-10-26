import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/clock.dart';
import '../core/formatters.dart';
import '../core/time.dart';

/// The app-wide [Clock]. Tests and the debug entry point override it.
final clockProvider = Provider<Clock>((ref) => const SystemClock());

/// Zone rules for turning picked wall-clock times into instants (TIME-4).
final timeZoneRulesProvider = Provider<TimeZoneRules>(
  (ref) => const DeviceTimeZoneRules(),
);

/// The formatting locale (TIME-7): the device locale, falling back to
/// English when intl has no data for it. `main.dart` loads date symbols
/// with `initializeDateFormatting()` before the first frame.
final appLocaleProvider = Provider<String>((ref) {
  final tag = PlatformDispatcher.instance.locale.toLanguageTag();
  return Intl.verifiedLocale(
        tag,
        NumberFormat.localeExists,
        onFailure: (_) => 'en',
      ) ??
      'en';
});

final numberFormatterProvider = Provider<NumberFormatter>(
  (ref) => NumberFormatter(ref.watch(appLocaleProvider)),
);

final dateFormatterProvider = Provider<DateFormatter>(
  (ref) => DateFormatter(ref.watch(appLocaleProvider)),
);

/// Counts the app's returns from the background (`DraftExpiryWatcher`).
/// Providers that read "today" from [clockProvider] but otherwise rebuild
/// only on data changes watch it, so a week that ended while the app was
/// away is seen on resume (the streak pill, STREAK-10).
final resumeCountProvider = NotifierProvider<ResumeCount, int>(ResumeCount.new);

class ResumeCount extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}
