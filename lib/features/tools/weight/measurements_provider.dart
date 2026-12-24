import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/models.dart';

/// All body measurements, newest first (BODY-4), live.
final measurementsProvider = StreamProvider.autoDispose<List<BodyMeasurement>>(
  (ref) => ref.watch(bodyMeasurementRepositoryProvider).watchAll(),
);
