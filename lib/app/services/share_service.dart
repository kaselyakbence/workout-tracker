import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the system share sheet (HOME-5). An interface so tests can
/// record what would be shared.
abstract interface class ShareService {
  Future<void> shareText(String text, {String? subject});
}

/// `share_plus`: Android's share sheet (ACTION_SEND); no network.
final class SystemShareService implements ShareService {
  const SystemShareService();

  @override
  Future<void> shareText(String text, {String? subject}) =>
      SharePlus.instance.share(ShareParams(text: text, subject: subject));
}

final shareServiceProvider = Provider<ShareService>(
  (ref) => const SystemShareService(),
);
