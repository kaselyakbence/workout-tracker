import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../providers.dart';

/// Deletes expired drafts (DRAFT-4) with the stored retention setting.
/// Runs on launch and on resume ([DraftExpiryWatcher]) and when Home loads.
/// The setting is read from the store, not the in-memory provider, which
/// may not have loaded yet at launch.
Future<int> purgeExpiredDrafts(WidgetRef ref) async {
  final entries = ref.read(entryRepositoryProvider);
  final settings = await ref.read(settingsRepositoryProvider).load();
  return entries.purgeExpiredDrafts(retentionDays: settings.draftRetentionDays);
}

/// Discards a routine run left for 12 hours (ROUT-10); its entries stay
/// and finished work records a completion (RC-1).
Future<bool> discardExpiredRun(WidgetRef ref) => ref
    .read(runRepositoryProvider)
    .discardIfExpired(
      nowMillis: ref.read(clockProvider).now().millisecondsSinceEpoch,
    );

/// Runs [purgeExpiredDrafts] and [discardExpiredRun] when the app starts
/// and whenever it returns from the background (DRAFT-4, ROUT-10), and
/// bumps [resumeCountProvider] on each return. No background job is needed.
class DraftExpiryWatcher extends ConsumerStatefulWidget {
  const DraftExpiryWatcher({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DraftExpiryWatcher> createState() => _DraftExpiryWatcherState();
}

class _DraftExpiryWatcherState extends ConsumerState<DraftExpiryWatcher>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _purge();
  }

  void _purge() {
    purgeExpiredDrafts(ref);
    discardExpiredRun(ref);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _purge();
    ref.read(resumeCountProvider.notifier).bump();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
