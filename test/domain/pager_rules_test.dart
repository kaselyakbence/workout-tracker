import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/pager_rules.dart';

void main() {
  group('PagerRules.litPage (FIX-37)', () {
    test('a settled page is lit', () {
      for (var i = 0; i < 5; i++) {
        expect(PagerRules.litPage(i.toDouble(), 5), i);
      }
    });

    test('switches at the halfway point', () {
      expect(PagerRules.litPage(1.49, 5), 1);
      expect(PagerRules.litPage(1.4999, 5), 1);
      expect(PagerRules.litPage(1.5, 5), 2);
      expect(PagerRules.litPage(1.51, 5), 2);
    });

    test('screen 54: Cardio 64 % visible lights only Cardio', () {
      // Swiping from Exercises (1) to Cardio (2), and back from Routines.
      expect(PagerRules.litPage(1.64, 5), 2);
      expect(PagerRules.litPage(2.36, 5), 2);
    });

    test('overscroll at either end stays on the end page', () {
      expect(PagerRules.litPage(-0.3, 5), 0);
      expect(PagerRules.litPage(4.4, 5), 4);
      expect(PagerRules.litPage(4.7, 5), 4);
    });

    test('no pages or no position reads as the first page', () {
      expect(PagerRules.litPage(2, 0), 0);
      expect(PagerRules.litPage(double.nan, 5), 0);
    });
  });
}
