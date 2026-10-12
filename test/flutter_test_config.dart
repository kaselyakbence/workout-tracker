import 'dart:async';

import 'package:intl/date_symbol_data_local.dart';

/// Runs before every test file (flutter_test convention): loads intl date
/// symbols, as `main.dart` does at startup.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await initializeDateFormatting();
  await testMain();
}
