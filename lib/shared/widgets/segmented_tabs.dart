import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// One option of a [SegmentedTabs].
typedef Segment<T> = ({T value, String label});

/// Pill track with an accent-filled selected segment.
///
/// Used for the Log/History/Graph tabs, theme, unit, type and week start.
/// With [expand] (default) the segments share the full width equally;
/// otherwise the control hugs its content (e.g. "Mon | Sun").
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expand = true,
  });

  final List<Segment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final children = [
      for (final s in segments)
        _SegmentButton(
          label: s.label,
          selected: s.value == selected,
          onTap: onChanged == null ? null : () => onChanged!(s.value),
          expand: expand,
        ),
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpace.xxs),
      decoration: BoxDecoration(
        color: t.raised,
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: Border.all(color: t.line),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: expand
            ? [for (final c in children) Expanded(child: c)]
            : children,
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.expand,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.segmentInner);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? t.accent : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.minTouch),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: expand ? AppSpace.xs : AppSpace.xl,
                vertical: AppSpace.sm,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: context.text.body.copyWith(
                    color: selected ? t.onAccent : t.text,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
