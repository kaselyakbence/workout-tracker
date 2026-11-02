import 'package:flutter/widgets.dart';

import '../../app/motion.dart';
import '../../core/motion.dart';

/// A column of keyed rows that animates changes: a row that arrives after
/// the first build slides in from the right over `AppMotion.newSet`
/// (ANIM-6), and a row that goes collapses over `AppMotion.rowCollapse`
/// (ANIM-9), drawn as it last was, not tappable and hidden from screen
/// readers. Rows that stay are rebuilt as usual. Reduced motion: changes
/// show at once.
///
/// [builder] gets the row's entrance animation (null when it is not
/// entering), so a row can animate its own parts with it (the set's
/// numbers tick in).
class AnimatedRows<T> extends StatefulWidget {
  const AnimatedRows({
    super.key,
    required this.items,
    required this.keyOf,
    required this.builder,
    this.animateFirst = false,
  });

  final List<T> items;
  final Object Function(T item) keyOf;
  final Widget Function(BuildContext context, T item, Animation<double>? enter)
  builder;

  /// The rows of the first build slide in too (the first set, added to an
  /// empty list that this widget replaced).
  final bool animateFirst;

  @override
  State<AnimatedRows<T>> createState() => _AnimatedRowsState<T>();
}

class _Row<T> {
  _Row(this.key, this.item);

  final Object key;
  T item;
  AnimationController? enter;
  AnimationController? exit;
}

class _AnimatedRowsState<T> extends State<AnimatedRows<T>>
    with TickerProviderStateMixin {
  late List<_Row<T>> _rows;

  @override
  void initState() {
    super.initState();
    _rows = [for (final i in widget.items) _Row(widget.keyOf(i), i)];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animateFirst || _first) return;
    _first = true;
    if (reducedMotion(context)) return;
    for (final row in _rows) {
      row.enter = _entering();
    }
  }

  var _first = false;

  AnimationController _entering() =>
      AnimationController(vsync: this, duration: AppMotion.newSet)..forward();

  @override
  void didUpdateWidget(AnimatedRows<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final still = reducedMotion(context);
    final old = {for (final r in _rows) r.key: r};
    final next = <_Row<T>>[];
    for (final item in widget.items) {
      final key = widget.keyOf(item);
      final row = old.remove(key);
      if (row == null) {
        final added = _Row(key, item);
        if (!still) added.enter = _entering();
        next.add(added);
      } else {
        // A row removed and back again (an undo) stops collapsing.
        row
          ..item = item
          ..exit?.dispose()
          ..exit = null;
        next.add(row);
      }
    }
    // The rows that went collapse where they were.
    for (final (index, row) in _rows.indexed) {
      if (!old.containsKey(row.key)) continue;
      if (still) {
        _drop(row);
        continue;
      }
      row.exit ??= AnimationController(
        vsync: this,
        duration: AppMotion.rowCollapse,
        value: 1,
      )..reverse().whenComplete(() => _gone(row));
      next.insert(index.clamp(0, next.length), row);
    }
    _rows = next;
  }

  void _gone(_Row<T> row) {
    if (!mounted || !_rows.contains(row) || row.exit == null) return;
    setState(() => _rows.remove(row));
    _drop(row);
  }

  void _drop(_Row<T> row) {
    row.enter?.dispose();
    row.exit?.dispose();
    row
      ..enter = null
      ..exit = null;
  }

  @override
  void dispose() {
    _rows.forEach(_drop);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = AppMotion.enter.curve;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in _rows)
          KeyedSubtree(
            key: ValueKey(row.key),
            child: switch ((row.enter, row.exit)) {
              (_, final AnimationController exit) => IgnorePointer(
                child: ExcludeSemantics(
                  child: SizeTransition(
                    sizeFactor: CurvedAnimation(parent: exit, curve: curve),
                    child: FadeTransition(
                      opacity: exit,
                      child: widget.builder(context, row.item, null),
                    ),
                  ),
                ),
              ),
              (final AnimationController enter, _) => SlideTransition(
                position: Tween(
                  begin: const Offset(1, 0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(parent: enter, curve: curve)),
                child: widget.builder(context, row.item, enter),
              ),
              _ => widget.builder(context, row.item, null),
            },
          ),
      ],
    );
  }
}
