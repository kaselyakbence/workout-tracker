import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/models/models.dart';

/// The exercise's draft (or `null`), live (LOG-8, DRAFT-1).
final draftProvider = StreamProvider.autoDispose.family<EntryDetail?, String>(
  (ref, exerciseId) =>
      ref.watch(entryRepositoryProvider).watchDraftFor(exerciseId),
);
