/// Remaining lifetime of a draft for display (DRAFT-7): 0 means "today".
final class DraftExpiry {
  const DraftExpiry(this.days);

  /// Whole days remaining, rounded up; 0 when under 24 hours remain.
  final int days;

  @override
  bool operator ==(Object other) => other is DraftExpiry && other.days == days;

  @override
  int get hashCode => days.hashCode;

  @override
  String toString() => 'DraftExpiry($days)';
}

/// Draft expiry rules (PRODUCT_SPEC DRAFT-4, DRAFT-7).
///
/// A draft expires at `createdAt + retentionDays * 24h`. Days are fixed
/// 24-hour spans, so DST changes do not shift expiry.
abstract final class DraftPolicy {
  static const minRetentionDays = 1;
  static const maxRetentionDays = 14;
  static const defaultRetentionDays = 3;

  static const _msPerDay = 24 * 60 * 60 * 1000;

  static int expiresAtMillis(int createdAtMillis, int retentionDays) =>
      createdAtMillis + retentionDays * _msPerDay;

  static bool isExpired({
    required int createdAtMillis,
    required int retentionDays,
    required int nowMillis,
  }) => nowMillis >= expiresAtMillis(createdAtMillis, retentionDays);

  /// Drafts created at or before this instant are expired at [nowMillis].
  static int expiryCutoffMillis({
    required int nowMillis,
    required int retentionDays,
  }) => nowMillis - retentionDays * _msPerDay;

  static DraftExpiry expiresIn({
    required int expiresAtMillis,
    required int nowMillis,
  }) {
    final remaining = expiresAtMillis - nowMillis;
    if (remaining < _msPerDay) return const DraftExpiry(0);
    return DraftExpiry((remaining + _msPerDay - 1) ~/ _msPerDay);
  }

  /// One stepper step (±1 day) for the retention setting, or `null` when it
  /// would leave 1..14 (the button is disabled).
  static int? stepRetentionDays(int days, int direction) {
    final next = days + direction.sign;
    return next < minRetentionDays || next > maxRetentionDays ? null : next;
  }

  static int clampRetentionDays(int days) =>
      days.clamp(minRetentionDays, maxRetentionDays);
}
