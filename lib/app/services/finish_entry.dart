import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';

/// Finishes the draft [entryId] (LOG-6, DRAFT-6 "Save as finished"). Every
/// way of finishing an exercise goes through here; the header's streak
/// pill follows the finished entries by itself (STREAK-10).
Future<void> finishEntry(WidgetRef ref, String entryId) =>
    ref.read(entryRepositoryProvider).finishDraft(entryId);
