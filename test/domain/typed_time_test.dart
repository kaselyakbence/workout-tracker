import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/typed_time.dart';

void main() {
  group('TypedTime (POP-2)', () {
    test('fields: minutes as typed, seconds as two digits', () {
      expect(TypedTime.fields(105), (minutes: '1', seconds: '45'));
      expect(TypedTime.fields(0), (minutes: '0', seconds: '00'));
      expect(TypedTime.fields(6000), (minutes: '100', seconds: '00'));
    });

    test('whole numbers; an empty field counts as 0', () {
      expect(TypedTime.seconds('1', '45', TypedTimeKind.rest), 105);
      expect(TypedTime.seconds('', '45', TypedTimeKind.rest), 45);
      expect(TypedTime.seconds('2', '', TypedTimeKind.rest), 120);
      expect(TypedTime.seconds('', '', TypedTimeKind.rest), 0);
    });

    test('seconds above 59 carry into the minutes', () {
      expect(TypedTime.seconds('1', '75', TypedTimeKind.rest), 135);
      expect(TypedTime.seconds('', '90', TypedTimeKind.goal), 90);
    });

    test('the largest value: 59:59 for a rest and a goal (PROPOSED)', () {
      expect(TypedTimeKind.rest.maxSeconds, 3599);
      expect(TypedTimeKind.goal.maxSeconds, 3599);
      expect(TypedTime.seconds('59', '59', TypedTimeKind.rest), 3599);
      expect(TypedTime.seconds('59', '99', TypedTimeKind.rest), 3599);
      expect(TypedTime.seconds('99', '00', TypedTimeKind.goal), 3599);
    });

    test('999 minutes for a cardio duration, minutes above 59 (POP-5)', () {
      expect(TypedTime.seconds('100', '0', TypedTimeKind.duration), 6000);
      expect(TypedTime.seconds('25', '00', TypedTimeKind.duration), 1500);
      expect(TypedTimeKind.duration.maxSeconds, 999 * 60 + 59);
      expect(
        TypedTime.seconds('999', '99', TypedTimeKind.duration),
        999 * 60 + 59,
      );
    });

    test('digits per field', () {
      expect(TypedTimeKind.rest.minuteDigits, 2);
      expect(TypedTimeKind.goal.minuteDigits, 2);
      expect(TypedTimeKind.duration.minuteDigits, 3);
      expect(TypedTime.secondDigits, 2);
    });

    test('anything but digits counts as nothing typed', () {
      expect(TypedTime.seconds('1a', '4.5', TypedTimeKind.rest), 0);
    });
  });
}
