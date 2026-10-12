import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock.dart';
import '../core/time.dart';

/// The app-wide [Clock]. Tests override it with a fixed clock.
final clockProvider = Provider<Clock>((ref) => const SystemClock());

/// Zone rules for turning picked wall-clock times into instants (TIME-4).
final timeZoneRulesProvider = Provider<TimeZoneRules>(
  (ref) => const DeviceTimeZoneRules(),
);
