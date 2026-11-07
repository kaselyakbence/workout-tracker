/// Where the History tab opens: the session [entryId], scrolled into view,
/// with set [setId] lit for a moment (the details sheet's rows, PR-9).
final class HistoryFocus {
  const HistoryFocus({required this.entryId, required this.setId});

  final String entryId;
  final String setId;

  /// From `Routes.exerciseRecord`'s query (`tab=history&entry=…&set=…`);
  /// null when it has none.
  static HistoryFocus? fromQuery(Map<String, String> query) {
    final entry = query['entry'];
    final set = query['set'];
    if (query['tab'] != 'history' || entry == null || set == null) {
      return null;
    }
    return HistoryFocus(entryId: entry, setId: set);
  }
}
