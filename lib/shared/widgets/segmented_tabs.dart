import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// One option of a [SegmentedTabs].
typedef Segment<T> = ({T value, String label});

/// Where a [SegmentedTabs] sits, which decides its track style.
enum SegmentedTrack {
  /// On a screen or card: `raised` track, no border.
  raised,

  /// Inside a sheet: `bg` track with a 1 px `line` border.
  sunken,
}

/// Pill track with an accent-filled selected segment (wireframes: theme,
/// unit, type, week start, Log/History/Graph).
///
/// With [segmentWidth] null the segments share the width equally;
/// otherwise each is that wide and the control hugs its content.
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.track = SegmentedTrack.raised,
    this.segmentWidth,
    this.segmentHeight = 44,
  });

  final List<Segment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;
  final SegmentedTrack track;
  final double? segmentWidth;
  final double segmentHeight;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final expand = segmentWidth == null;
    final children = <Widget>[];
    for (var i = 0; i < segments.length; i++) {
      final s = segments[i];
      final button = _SegmentButton(
        label: s.label,
        selected: s.value == selected,
        onTap: onChanged == null ? null : () => onChanged!(s.value),
        width: segmentWidth,
        height: segmentHeight,
      );
      if (i > 0) children.add(const SizedBox(width: AppSpace.xxs));
      children.add(expand ? Expanded(child: button) : button);
    }
    return Container(
      padding: const EdgeInsets.all(AppSpace.xxs),
      decoration: BoxDecoration(
        color: track == SegmentedTrack.raised ? t.raised : t.bg,
        borderRadius: BorderRadius.circular(AppRadius.segmentTrack),
        border: track == SegmentedTrack.sunken
            ? Border.all(color: t.line)
            : null,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.width,
    required this.height,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.segment);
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
            constraints: BoxConstraints(
              minHeight: height,
              minWidth: width ?? 0,
              maxWidth: width ?? double.infinity,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.xxs),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: context.text.chip.copyWith(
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
