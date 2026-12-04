import 'dart:math' as math;

import 'models/models.dart';

/// A group as the first and last index of its members (both inclusive).
typedef SupersetSpan = (int, int);

/// The links between a routine's exercises (SSET-1, SSET-2). A list of
/// flags parallel to the items says "linked with the next one"; a group is
/// derived: 2 to 4 neighbours joined by links, none of them cardio. A flag
/// that forms no group (on the last item, next to cardio, past the fourth
/// member) links nothing, and [normalize] clears it.
abstract final class SupersetLinks {
  /// SSET-1: at most 4 exercises in a group.
  static const maxGroup = 4;

  static bool _joins(int i, List<bool> linked, List<bool> linkable) =>
      i + 1 < linked.length && linked[i] && linkable[i] && linkable[i + 1];

  /// The groups, in order.
  static List<SupersetSpan> groups(List<bool> linked, List<bool> linkable) {
    final out = <SupersetSpan>[];
    var i = 0;
    while (i < linked.length) {
      var end = i;
      while (end - i + 1 < maxGroup && _joins(end, linked, linkable)) {
        end++;
      }
      if (end > i) out.add((i, end));
      i = end + 1;
    }
    return out;
  }

  /// The flags that form [groups], and no others.
  static List<bool> normalize(List<bool> linked, List<bool> linkable) {
    final out = List.filled(linked.length, false);
    for (final (start, end) in groups(linked, linkable)) {
      for (var k = start; k < end; k++) {
        out[k] = true;
      }
    }
    return out;
  }

  /// The group of the item at [i], or null when it is in none.
  static SupersetSpan? groupOf(
    int i,
    List<bool> linked,
    List<bool> linkable,
  ) => groups(
    linked,
    linkable,
  ).where((g) => g.$1 <= i && i <= g.$2).firstOrNull;

  static int _size(int i, List<bool> linked, List<bool> linkable) {
    final g = groupOf(i, linked, linkable);
    return g == null ? 1 : g.$2 - g.$1 + 1;
  }

  /// Whether the items at [i] and [i] + 1 are linked now.
  static bool isLinked(int i, List<bool> linked, List<bool> linkable) {
    final g = groupOf(i, linked, linkable);
    return g != null && i < g.$2;
  }

  /// SSET-2: the link between [i] and [i] + 1 can be made: both are
  /// strength or timed exercises, and the group stays at 4 or fewer.
  static bool canLink(int i, List<bool> linked, List<bool> linkable) =>
      i + 1 < linked.length &&
      linkable[i] &&
      linkable[i + 1] &&
      !isLinked(i, linked, linkable) &&
      _size(i, linked, linkable) + _size(i + 1, linked, linkable) <= maxGroup;

  /// The icon between [i] and [i] + 1 works: unlinking always does.
  static bool canToggle(int i, List<bool> linked, List<bool> linkable) =>
      isLinked(i, linked, linkable) || canLink(i, linked, linkable);

  /// A tap on the icon between [i] and [i] + 1; unlinking splits a group.
  /// A disabled link changes nothing.
  static List<bool> toggle(int i, List<bool> linked, List<bool> linkable) {
    final flags = normalize(linked, linkable);
    if (isLinked(i, flags, linkable)) {
      flags[i] = false;
    } else if (canLink(i, flags, linkable)) {
      flags[i] = true;
    }
    return normalize(flags, linkable);
  }

  /// The flags after the item at [i] is removed: the members either side
  /// of it stay linked, and a group of two is dissolved (SSET-2).
  static List<bool> remove(int i, List<bool> linked) => [
    for (var k = 0; k < linked.length; k++)
      if (k == i - 1)
        linked[k] && linked[i]
      else if (k != i)
        linked[k],
  ];

  /// A drag from [from] to [to] (the index in the list after the move).
  /// Dragging an exercise out of a group breaks its link (SSET-2); dropped
  /// between two linked exercises it joins their group when the group has
  /// room and it is not cardio, else that group is split there.
  static List<bool> move(
    int from,
    int to,
    List<bool> linked,
    List<bool> linkable,
  ) {
    final movedLinkable = linkable[from];
    final flags = remove(from, normalize(linked, linkable));
    final able = [...linkable]..removeAt(from);
    var joins = false;
    final before = to - 1;
    if (before >= 0 && before < flags.length && flags[before]) {
      joins = movedLinkable && _size(before, flags, able) < maxGroup;
      if (!joins) flags[before] = false;
    }
    flags.insert(to, joins);
    able.insert(to, movedLinkable);
    return normalize(flags, able);
  }

  /// The flags of [ids] from the set of ids linked with the next one.
  static List<bool> flags(List<String> ids, Set<String> linkedNext) => [
    for (final id in ids) linkedNext.contains(id),
  ];

  /// The ids linked with the next one, for storing.
  static Set<String> linkedIds(List<String> ids, List<bool> flags) => {
    for (var k = 0; k < ids.length; k++)
      if (flags[k]) ids[k],
  };

  /// A run's first flags (SSET-1): an item stays linked only when the
  /// routine's next exercise is in the run too, so a hidden exercise left
  /// out (ROUT-3) breaks the link across it.
  static List<bool> startFlags(
    List<String> routineIds,
    Set<String> linkedNext, {
    required Set<String> kept,
  }) => [
    for (var k = 0; k < routineIds.length; k++)
      if (kept.contains(routineIds[k]))
        linkedNext.contains(routineIds[k]) &&
            k + 1 < routineIds.length &&
            kept.contains(routineIds[k + 1]),
  ];

  /// "Finish and update routine" (ROUT-9): the links kept in the updated
  /// list [kept], where two linked run neighbours both stay, side by side.
  static Set<String> keptLinks(
    List<String> runIds,
    List<bool> runFlags, {
    required List<String> kept,
  }) => {
    for (var k = 0; k + 1 < kept.length; k++)
      if (runIds.indexOf(kept[k]) case final j
          when j >= 0 &&
              runFlags[j] &&
              j + 1 < runIds.length &&
              runIds[j + 1] == kept[k + 1])
        kept[k],
  };

  /// The run screen's blocks (SSET-3): each group as one block, every
  /// other item alone, in run order. A cardio item (a swap) breaks a group.
  static List<List<RunItem>> runBlocks(
    RoutineRun run, {
    required Set<String> cardio,
  }) {
    final items = run.items;
    final spans = groups(
      [for (final i in items) i.linkedNext],
      [for (final i in items) !cardio.contains(i.exerciseId)],
    );
    final out = <List<RunItem>>[];
    var k = 0;
    for (final (start, end) in spans) {
      for (; k < start; k++) {
        out.add([items[k]]);
      }
      out.add(items.sublist(start, end + 1));
      k = end + 1;
    }
    for (; k < items.length; k++) {
      out.add([items[k]]);
    }
    return out;
  }

  /// The members the combined Log shows (SSET-4): those still to do, not
  /// skipped (a skipped member leaves the group for this run).
  static List<String> toDo(List<RunItem> group, {required Set<String> done}) =>
      [
        for (final i in group)
          if (!i.skipped && !done.contains(i.exerciseId)) i.exerciseId,
      ];
}

/// One slot of a round in THIS SESSION: member [member]'s set, or `null`
/// for "Up next".
typedef SupersetSlot<T> = ({int member, T? set});

/// A round of THIS SESSION on the combined Log (SSET-4).
typedef SupersetRound<T> = ({int number, List<SupersetSlot<T>> slots});

/// The rounds of the combined Log (SSET-4 to SSET-6). A member's k-th set
/// is in round k; rounds may be uneven (SSET-5).
abstract final class SupersetRounds {
  /// The member the combined Log opens on: the first with fewer sets than
  /// the most (it completes the round), else the first (a new round).
  static int firstToDo(List<int> counts) {
    if (counts.isEmpty) return 0;
    final most = counts.reduce(math.max);
    final behind = counts.indexWhere((c) => c < most);
    return behind < 0 ? 0 : behind;
  }

  /// SSET-5: Add set moves to the next member; after the last a new round.
  static int nextAfter(int member, int count) => (member + 1) % count;

  /// SSET-6: the rest timer starts only after the last member of a round.
  static bool restsAfter(int member, int count) => member == count - 1;

  /// SSET-6: the longest rest time among the members (0 = no rest).
  static int restSeconds(List<int> memberRests) =>
      memberRests.isEmpty ? 0 : memberRests.reduce(math.max);

  /// "Round N": the round of the selected member's next set.
  static int round(List<int> counts, int selected) => counts[selected] + 1;

  /// THIS SESSION grouped by round: each member's set of that round in
  /// member order, and the selected member's next set as "Up next".
  static List<SupersetRound<T>> rows<T>(
    List<List<T>> setsByMember, {
    required int selected,
  }) {
    final most = setsByMember.fold(0, (m, s) => math.max(m, s.length));
    final upNext = setsByMember[selected].length;
    final total = math.max(most, upNext + 1);
    return [
      for (var r = 0; r < total; r++)
        (
          number: r + 1,
          slots: [
            for (var m = 0; m < setsByMember.length; m++)
              if (r < setsByMember[m].length)
                (member: m, set: setsByMember[m][r])
              else if (m == selected && r == upNext)
                (member: m, set: null),
          ],
        ),
    ];
  }
}
