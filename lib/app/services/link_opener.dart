import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_info.dart';

/// Opens a web page outside the app (the privacy policy, PRIV-1). The app
/// makes no network calls itself; the browser does.
abstract interface class LinkOpener {
  /// `false` when no app could open [url].
  Future<bool> open(Uri url);
}

class SystemLinkOpener implements LinkOpener {
  const SystemLinkOpener();

  @override
  Future<bool> open(Uri url) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } on Exception {
      return false;
    }
  }
}

final linkOpenerProvider = Provider<LinkOpener>(
  (ref) => const SystemLinkOpener(),
);

/// Whether Settings > About shows the Legal notice row (PRIV-3). Tests
/// override it; the app reads [AppInfo.showLegalNotice].
final legalNoticeEnabledProvider = Provider<bool>(
  (ref) => AppInfo.showLegalNotice,
);
