import 'package:flutter/foundation.dart';

import '../../domain/models/models.dart';

/// What the combined Log of a superset (SSET-4 to SSET-6) tells the Log
/// tab of one of its members. Each member keeps its own Log tab (its
/// steppers, Time card, warnings and draft); the combined Log only
/// switches between them and decides what happens after Add set.
final class SupersetMember {
  const SupersetMember({
    required this.members,
    required this.index,
    required this.onAdded,
    required this.onEditOther,
    required this.editRequest,
    required this.holdRest,
  });

  /// The group's exercises in order; this tab's is `members[index]`.
  final List<Exercise> members;
  final int index;

  /// A set was added for this member (SSET-5, SSET-6): the combined Log
  /// moves on and starts the rest after the round's last member, unless
  /// [restHandled]: the stopwatch's Add already did (TIME-10).
  final void Function({required bool restHandled}) onAdded;

  /// The pencil on another member's set: the combined Log switches to it
  /// and asks its tab to edit the set.
  final void Function(int member, WorkoutSet set) onEditOther;

  /// A set of this member to load for editing (from [onEditOther]); the
  /// tab clears it once taken.
  final ValueNotifier<WorkoutSet?> editRequest;

  /// The rest the stopwatch's Add starts for this member (SSET-6): the
  /// group's longest rest for the round's last member, else 0.
  final int holdRest;

  Exercise get exercise => members[index];
}
