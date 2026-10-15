/// Why a name was rejected.
enum NameError { empty, tooLong }

/// Name rules for exercises (EX-1) and categories (EX-10).
abstract final class NameRules {
  static const exerciseMaxLength = 60;
  static const categoryMaxLength = 40;

  /// ROUT-1 (sprint 2).
  static const routineMaxLength = 40;

  /// The stored form: trimmed.
  static String normalize(String raw) => raw.trim();

  /// The uniqueness key: trimmed and lower-cased (case-insensitive unique).
  static String key(String raw) => raw.trim().toLowerCase();

  /// `null` when valid. Length counts Unicode code points.
  static NameError? validate(String raw, {required int maxLength}) {
    final name = normalize(raw);
    if (name.isEmpty) return NameError.empty;
    if (name.runes.length > maxLength) return NameError.tooLong;
    return null;
  }
}
