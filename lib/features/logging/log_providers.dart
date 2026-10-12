import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/models/models.dart';

/// The exercise's draft (or `null`), live (LOG-8, DRAFT-1).
final draftProvider = StreamProvider.autoDispose.family<EntryDetail?, String>(
  (ref, exerciseId) =>
      ref.watch(entryRepositoryProvider).watchDraftFor(exerciseId),
);

/// The last set of the most recent finished entry, for LOG-3.
final lastFinishedSetProvider = FutureProvider.autoDispose
    .family<SetData?, String>(
      (ref, exerciseId) =>
          ref.watch(entryRepositoryProvider).lastFinishedSet(exerciseId),
    );
