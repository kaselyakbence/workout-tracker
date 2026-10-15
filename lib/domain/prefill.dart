/// Set-by-set pre-fill (PRODUCT_SPEC LOG-3', LOG-3a, LOG-3b; D39).
///
/// When the user is about to add item *k* (a strength set, or a cardio
/// interval in CARD-6), where *k* = number of items already in the current
/// session + 1:
///   1. the most recent finished session's item *k*, if it has one;
///   2. else the item just added in the current session;
///   3. else [empty].
/// What the user changed for item *k* never carries over: item *k+1* comes
/// from the last session's item *k+1* again (LOG-3a).
abstract final class Prefill {
  static T next<T>({
    required List<T> lastSession,
    required List<T> current,
    required T empty,
  }) {
    final k = current.length + 1;
    if (lastSession.length >= k) return lastSession[k - 1];
    if (current.isNotEmpty) return current.last;
    return empty;
  }
}
