import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/statistics.dart';

void main() {
  group('StatisticsRules.chart (STATS-5, STATS-7)', () {
    test('heights are fractions of the top tick; the total adds up', () {
      final c = StatisticsRules.chart([0, 2, 5, 1]);
      expect(c.total, 8);
      expect(c.ticks, [0, 2, 4, 6, 8]);
      expect(c.fractions, [0.0, 0.25, 0.625, 0.125]);
    });

    test('an empty window has no points ("No data") but keeps its axis', () {
      final c = StatisticsRules.chart([0, 0, 0]);
      expect(c.total, 0);
      expect(c.fractions, isEmpty);
      expect(c.ticks.first, 0);
      expect(c.ticks.length, StatisticsRules.axisIntervals + 1);
    });
  });
}
