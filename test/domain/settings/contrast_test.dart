import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/settings/contrast.dart';

void main() {
  group('ContrastRules.ratio (WCAG)', () {
    test('black on white is 21 to 1, either way round', () {
      expect(ContrastRules.ratio(0xFF000000, 0xFFFFFFFF), closeTo(21, 1e-9));
      expect(ContrastRules.ratio(0xFFFFFFFF, 0xFF000000), closeTo(21, 1e-9));
    });

    test('a colour on itself is 1 to 1', () {
      expect(ContrastRules.ratio(0xFF2457E6, 0xFF2457E6), 1);
    });

    test('lime on the Neon light background is about 1.2 (THEME-15)', () {
      expect(ContrastRules.ratio(0xFFC8F25C, 0xFFF4F5F2), closeTo(1.2, 0.05));
    });
  });

  group('ContrastRules.markUsesPrimary (THEME-15)', () {
    test('primary with 3:1 on the background is the mark', () {
      // Cobalt light, Neon dark.
      expect(ContrastRules.markUsesPrimary(0xFF2457E6, 0xFFE9EDF2), isTrue);
      expect(ContrastRules.markUsesPrimary(0xFFC8F25C, 0xFF0E0F11), isTrue);
    });

    test('lime on Neon light is a fill only', () {
      expect(ContrastRules.markUsesPrimary(0xFFC8F25C, 0xFFF4F5F2), isFalse);
    });

    test('exactly 3:1 counts', () {
      // #949494 on white is about 3.03; #959595 is about 2.99.
      expect(ContrastRules.markUsesPrimary(0xFF949494, 0xFFFFFFFF), isTrue);
      expect(ContrastRules.markUsesPrimary(0xFF959595, 0xFFFFFFFF), isFalse);
    });
  });
}
