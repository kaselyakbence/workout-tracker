import 'models/models.dart';
import 'validation/cardio_rules.dart';

/// How a field's interval values add up on the History card (INT-7):
/// Distance and Calories are summed, everything else is the
/// duration-weighted average.
enum CardioAggregate { total, average }

/// A session read as intervals and totals (INT-1, INT-7, INT-12). Pure:
/// History, the Graph, Home and the Log all read a session through it.
abstract final class CardioSummary {
  static CardioAggregate aggregateOf(CardioField? field) =>
      switch (field?.preset) {
        CardioPreset.distance || CardioPreset.calories => CardioAggregate.total,
        _ => CardioAggregate.average,
      };

  /// The session's intervals (INT-12): the stored ones, or, for a session
  /// without any (saved before v6, or a draft not yet split), one interval
  /// of its duration with the values of the fields that count per
  /// interval.
  static List<CardioInterval> intervalsOf(
    CardioData data,
    List<CardioField> fields,
  ) {
    if (data.intervals.isNotEmpty) return data.intervals;
    final perInterval = {
      for (final f in fields)
        if (f.scope == CardioScope.interval) f.id,
    };
    return [
      CardioInterval(
        durationSeconds: data.durationSeconds,
        values: {
          for (final e in data.values.entries)
            if (perInterval.contains(e.key)) e.key: e.value,
        },
      ),
    ];
  }

  /// The whole-session values (INT-5, INT-12): the stored ones for a
  /// session with intervals; else the values of the fields that count
  /// once per session (an unknown field id counts as one).
  static Map<String, double> sessionValuesOf(
    CardioData data,
    List<CardioField> fields,
  ) {
    if (data.intervals.isNotEmpty) return data.values;
    final perInterval = {
      for (final f in fields)
        if (f.scope == CardioScope.interval) f.id,
    };
    return {
      for (final e in data.values.entries)
        if (!perInterval.contains(e.key)) e.key: e.value,
    };
  }

  /// One value per field as the History card shows it (INT-7): interval
  /// values summed (Distance, Calories) or averaged by duration over the
  /// intervals that have one; whole-session values as entered. A session
  /// without intervals keeps its values (INT-12).
  static Map<String, double> values(CardioData data, List<CardioField> fields) {
    if (data.intervals.isEmpty) return data.values;
    final byId = {for (final f in fields) f.id: f};
    final sums = <String, double>{};
    final weights = <String, int>{};
    for (final i in data.intervals) {
      for (final e in i.values.entries) {
        final total = aggregateOf(byId[e.key]) == CardioAggregate.total;
        sums[e.key] =
            (sums[e.key] ?? 0) +
            (total ? e.value : e.value * i.durationSeconds);
        weights[e.key] = (weights[e.key] ?? 0) + i.durationSeconds;
      }
    }
    return {
      for (final e in sums.entries)
        e.key: aggregateOf(byId[e.key]) == CardioAggregate.total
            ? e.value
            : e.value / weights[e.key]!,
      ...data.values,
    };
  }

  /// Whether [field]'s History value is an average of several intervals,
  /// shown with "avg" (INT-7; one interval, an old session and a
  /// whole-session value show none).
  static bool isAverage(CardioData data, CardioField field) =>
      data.intervals.length > 1 &&
      !data.values.containsKey(field.id) &&
      aggregateOf(field) == CardioAggregate.average &&
      data.intervals.any((i) => i.values.containsKey(field.id));

  /// Whether History shows the Intervals row (INT-7): more than one.
  static bool hasIntervalsRow(CardioData data) => data.intervals.length > 1;
}

/// Rules of the cardio Log with intervals (INT-2 to INT-5, INT-10).
abstract final class CardioIntervalLog {
  static const _max = CardioRules.maxDurationSeconds;

  /// The cards besides Duration (INT-2): visible per-interval fields in
  /// display order.
  static List<CardioField> cardFields(List<CardioField> fields) => [
    for (final f in CardioFieldOrder.sorted(fields))
      if (!f.hidden && f.scope == CardioScope.interval) f,
  ];

  /// The whole-session sheet's fields (INT-5): visible whole-session
  /// fields in display order; none skips the sheet.
  static List<CardioField> sessionFields(List<CardioField> fields) => [
    for (final f in CardioFieldOrder.sorted(fields))
      if (!f.hidden && f.scope == CardioScope.session) f,
  ];

  static Map<String, double> _cardValues(
    Map<String, double> values,
    List<CardioField> fields,
  ) {
    final ids = {for (final f in cardFields(fields)) f.id};
    return {
      for (final e in values.entries)
        if (ids.contains(e.key)) e.key: e.value,
    };
  }

  /// What the cards open with (INT-3, CARDIO-6): a draft's last interval
  /// (or its values when not yet split); else the last interval of the
  /// last finished session; else `00:00` and empty cards. Only the cards'
  /// fields keep values.
  static CardioInterval prefill({
    required List<CardioField> fields,
    CardioData? draft,
    CardioData? last,
  }) {
    final source = draft ?? last;
    if (source == null) return const CardioInterval(durationSeconds: 0);
    final interval = CardioSummary.intervalsOf(source, fields).last;
    return CardioInterval(
      durationSeconds: interval.durationSeconds,
      values: _cardValues(interval.values, fields),
    );
  }

  /// The intervals a draft holds (INT-10); none when not yet split.
  static List<CardioInterval> draftIntervals(CardioData? draft) =>
      draft?.intervals ?? const [];

  /// The whole-session values a draft holds (kept for the sheet).
  static Map<String, double> draftSessionValues(
    CardioData? draft,
    List<CardioField> fields,
  ) => draft == null
      ? const {}
      : {
          for (final e in CardioSummary.sessionValuesOf(draft, fields).entries)
            if (fields.any(
              (f) => f.id == e.key && f.scope == CardioScope.session,
            ))
              e.key: e.value,
        };

  static int total(List<CardioInterval> intervals) =>
      intervals.fold(0, (t, i) => t + i.durationSeconds);

  /// Add interval (or Save interval N, [replacing] its index): the card's
  /// duration is at least 1 second and the session stays within 24 hours.
  static bool canAdd(
    List<CardioInterval> intervals,
    CardioInterval card, {
    int? replacing,
  }) {
    if (card.durationSeconds < 1) return false;
    final others =
        total(intervals) -
        (replacing == null ? 0 : intervals[replacing].durationSeconds);
    return others + card.durationSeconds <= _max;
  }

  /// The card as an interval: only the cards' fields keep values.
  static CardioInterval toInterval(
    CardioInterval card,
    List<CardioField> fields,
  ) => CardioInterval(
    durationSeconds: card.durationSeconds,
    values: _cardValues(card.values, fields),
  );

  /// Finish session (INT-4): with a list, the list (unadded card values are
  /// ignored); with none, the card as one interval; `null` when neither
  /// has a duration.
  static List<CardioInterval>? toFinish(
    List<CardioInterval> intervals,
    CardioInterval card,
    List<CardioField> fields,
  ) {
    if (intervals.isNotEmpty) return intervals;
    if (card.durationSeconds < 1) return null;
    return [toInterval(card, fields)];
  }

  /// The total WARN-7 checks when Finish is tapped.
  static int finishTotal(List<CardioInterval> intervals, CardioInterval card) =>
      intervals.isNotEmpty ? total(intervals) : card.durationSeconds;

  /// What a draft save writes (INT-10, CARDIO-7): the intervals and the
  /// kept whole-session values; with no list, the card as an unsplit draft
  /// (its duration and values) while it has a duration; else `null` (no
  /// draft).
  static CardioData? toSave({
    required List<CardioInterval> intervals,
    required CardioInterval card,
    required Map<String, double> sessionValues,
    required List<CardioField> fields,
  }) {
    if (intervals.isNotEmpty) {
      return CardioData.ofIntervals(intervals, values: sessionValues);
    }
    if (card.durationSeconds < 1) return null;
    return CardioData(
      durationSeconds: card.durationSeconds,
      values: {..._cardValues(card.values, fields), ...sessionValues},
    );
  }

  /// The finished session (INT-4, INT-5): the intervals and the
  /// whole-session values entered in the sheet.
  static CardioData finished(
    List<CardioInterval> intervals,
    Map<String, double> sessionValues,
  ) => CardioData.ofIntervals(intervals, values: sessionValues);
}
