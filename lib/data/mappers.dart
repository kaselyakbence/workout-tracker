import 'dart:convert';

import '../core/time.dart';
import '../domain/models/models.dart';
import 'database/app_database.dart';

// Row (drift) -> domain model conversions.

extension CategoryRowMapper on CategoryRow {
  Category toModel() =>
      Category(id: id, name: name, hidden: hidden, createdAtMillis: createdAt);
}

extension ExerciseRowMapper on ExerciseRow {
  Exercise toModel() => Exercise(
    id: id,
    name: name,
    type: type,
    categoryId: categoryId,
    hidden: hidden,
    createdAtMillis: createdAt,
    restSeconds: restSeconds,
    weightUnit: weightUnit,
    cardioMetrics: decodeCardioMetrics(cardioMetrics),
  );
}

/// `cardio_metrics` JSON (a list of [CardioMetric] names) to the catalog-
/// ordered list; `null` stays `null`. Unreadable text reads as no metrics.
List<CardioMetric>? decodeCardioMetrics(String? json) {
  if (json == null) return null;
  try {
    final list = jsonDecode(json);
    return list is List ? CardioMetric.ordered(list.whereType<String>()) : [];
  } on FormatException {
    return const [];
  }
}

/// The `cardio_metrics` column value for [metrics] (catalog order).
String? encodeCardioMetrics(List<CardioMetric>? metrics) => metrics == null
    ? null
    : jsonEncode([
        for (final m in CardioMetric.ordered(metrics.map((m) => m.name)))
          m.name,
      ]);

extension EntryRowMapper on EntryRow {
  Entry toModel() => Entry(
    id: id,
    exerciseId: exerciseId,
    status: status,
    performedAt: ZonedInstant(performedAt, utcOffsetMinutes),
    notes: notes,
    createdAtMillis: createdAt,
    finishedAtMillis: finishedAt,
  );
}

extension SetRowMapper on WorkoutSetRow {
  WorkoutSet toModel() => WorkoutSet(
    id: id,
    entryId: entryId,
    position: position,
    data: SetData(reps: reps, weightKg: weightKg),
  );
}

extension CardioIntervalRowMapper on CardioIntervalRow {
  CardioInterval toModel() => CardioInterval(
    id: id,
    entryId: entryId,
    position: position,
    data: IntervalData(
      durationSeconds: durationSeconds,
      distanceM: distanceM,
      speedKmh: speedKmh,
      inclinePercent: inclinePercent,
      level: level,
      heartRateBpm: heartRateBpm,
      caloriesKcal: caloriesKcal,
    ),
  );
}

extension BodyMeasurementValueRowMapper on BodyMeasurementValueRow {
  MeasurementValue toModel() =>
      MeasurementValue(kind: kind, value: value, name: name, unit: unit);
}
