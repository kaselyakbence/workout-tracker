/// Build facts: written into backups (EXPORT_FORMAT `app`) and shown in
/// Settings > About (PRIV-1). Keep [version] and [build] in step with
/// `version:` in pubspec.yaml (checked by a unit test).
abstract final class AppInfo {
  static const version = '0.9.0';

  /// The build number after `+` in pubspec (Android's versionCode for the
  /// app bundle; split-per-ABI APKs add 1000 per ABI).
  static const build = 5;

  /// The hosted privacy policy on GitHub Pages (PRIV-5, PRIV-6):
  /// `docs/PRIVACY_POLICY.md` while ads are mock,
  /// `docs/PRIVACY_POLICY_LIVE.md` at go-live, published from this repository
  /// (D193). Builds up to 0.9.0 (5) open the address before it, which
  /// redirects here; changing the URL needs a new build.
  static const privacyPolicyUrl =
      'https://kaselyakbence.github.io/workout-tracker/privacy';

  /// The Legal notice row in Settings > About (PRIV-3, A73): off until the
  /// owner decides whether an Impressum is required.
  static const showLegalNotice = false;
}
