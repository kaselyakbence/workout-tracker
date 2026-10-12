import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/draft_policy.dart';

const hour = 60 * 60 * 1000;
const day = 24 * hour;

void main() {
  group('expiry (DRAFT-4)', () {
    const created = 1000000;

    test('expires at createdAt + retention days', () {
      expect(DraftPolicy.expiresAtMillis(created, 3), created + 3 * day);
    });

    test('boundaries', () {
      bool expired(int now) => DraftPolicy.isExpired(
        createdAtMillis: created,
        retentionDays: 3,
        nowMillis: now,
      );
      expect(expired(created + 3 * day - 1), isFalse);
      expect(expired(created + 3 * day), isTrue);
      expect(expired(created + 3 * day + 1), isTrue);
    });

    test('cutoff matches isExpired', () {
      const now = created + 5 * day;
      final cutoff = DraftPolicy.expiryCutoffMillis(
        nowMillis: now,
        retentionDays: 5,
      );
      expect(cutoff, created);
      expect(
        DraftPolicy.isExpired(
          createdAtMillis: cutoff,
          retentionDays: 5,
          nowMillis: now,
        ),
        isTrue,
      );
    });

    test('retention is clamped to 1..14', () {
      expect(DraftPolicy.clampRetentionDays(0), 1);
      expect(DraftPolicy.clampRetentionDays(3), 3);
      expect(DraftPolicy.clampRetentionDays(30), 14);
    });
  });

  group('expires in (DRAFT-7)', () {
    const expiresAt = 100 * day;
    for (final (remaining, expected) in [
      (3 * day, '3 days'),
      (2 * day + 1, '3 days'), // rounded up
      (2 * day, '2 days'),
      (day + 1, '2 days'),
      (day, '1 day'),
      (day - 1, 'today'),
      (hour, 'today'),
      (0, 'today'),
      (-hour, 'today'),
    ]) {
      test('${remaining / hour} h left = "$expected"', () {
        final expiry = DraftPolicy.expiresIn(
          expiresAtMillis: expiresAt,
          nowMillis: expiresAt - remaining,
        );
        expect(Strings.expiresIn(expiry), expected);
      });
    }
  });
}
