import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/errors.dart';
import 'package:workoutlog/domain/rating.dart';

/// The rating of a finished routine run (sprint 9, Z1; RATE-2 to RATE-5).
void main() {
  test('a score is 1 to 5 or none, never 0 (RATE-5)', () {
    for (final ok in [null, 1, 2, 3, 4, 5]) {
      expect(RatingRules.isValid(ok), isTrue, reason: '$ok');
      RatingRules.check(ok);
    }
    for (final bad in [0, -1, 6]) {
      expect(RatingRules.isValid(bad), isFalse, reason: '$bad');
      expect(
        () => RatingRules.check(bad),
        throwsA(isA<InvalidRatingException>()),
      );
    }
  });

  test('a tap sets the score, another star changes it, the same one '
      'clears it (RATE-3)', () {
    expect(RatingRules.tap(null, 4), 4);
    expect(RatingRules.tap(4, 2), 2);
    expect(RatingRules.tap(2, 5), 5);
    expect(RatingRules.tap(5, 5), isNull);
    expect(RatingRules.tap(1, 1), isNull);
  });

  test('the note is trimmed, and empty is none (RATE-5)', () {
    expect(RatingRules.note('  Felt strong. \n'), 'Felt strong.');
    expect(RatingRules.note('two\nlines'), 'two\nlines');
    for (final empty in [null, '', '   ', '\n\t']) {
      expect(RatingRules.note(empty), isNull);
    }
  });

  test('something to save: a score or a note (RATE-4)', () {
    expect(RatingRules.hasInput(null, ''), isFalse);
    expect(RatingRules.hasInput(null, '  \n'), isFalse);
    expect(RatingRules.hasInput(3, ''), isTrue);
    expect(RatingRules.hasInput(null, 'x'), isTrue);
    expect(RatingRules.hasInput(3, 'x'), isTrue);
  });

  test('the length in whole minutes, at least one (RATE-2)', () {
    int m(int seconds) =>
        RatingRules.minutes(startedAt: 5000, finishedAt: 5000 + seconds * 1000);
    expect(m(42 * 60), 42);
    expect(m(42 * 60 + 59), 42);
    expect(m(75 * 60), 75);
    expect(m(59), 1);
    expect(m(0), 1);
  });
}
