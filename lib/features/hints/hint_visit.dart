import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/hints.dart';

/// One screen visit's hint (HINT-2) for a screen's state: a visit lasts as
/// long as the state. The first due hint is picked when the screen's route
/// is current (never under a pushed page, dialog or sheet, so a replay's
/// cleared flags never fire on the hidden Home), [onShown] records it, and
/// after "Got it" ([dismissHint]) nothing else shows until the next visit.
mixin HintVisitState<W extends ConsumerStatefulWidget, T> on ConsumerState<W> {
  HintVisit<T> _visit = HintVisit<T>();

  /// The hint to show now, given the due ones in priority order.
  T? visitHint(List<T> due, {required void Function(T hint) onShown}) {
    if (_visit.shown == null && !(ModalRoute.isCurrentOf(context) ?? true)) {
      return null;
    }
    final hint = _visit.current(due);
    if (hint != null && _visit.shown == null) {
      // Recorded once, after this frame (no provider writes during build).
      _visit = _visit.show(hint);
      WidgetsBinding.instance.addPostFrameCallback((_) => onShown(hint));
    }
    return hint;
  }

  void dismissHint() => setState(() => _visit = _visit.dismiss());
}
