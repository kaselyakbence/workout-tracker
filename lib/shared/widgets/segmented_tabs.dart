import 'package:flutter/material.dart';

import '../../app/motion.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/motion.dart';

/// One option of a [SegmentedTabs].
typedef Segment<T> = ({T value, String label});

/// Where a [SegmentedTabs] sits, which decides its track style.
enum SegmentedTrack {
  /// On a screen or card: `track` track, no border.
  raised,

  /// Inside a sheet: `bg` track with a 1 px `border` border.
  sunken,

  /// Screen tabs (Log | History | Graph): `surface` track with a 1 px
  /// `border` border, radius 16, segments radius 12.
  tabs,

  /// On a screen, styled like an input field (Edit exercise's Weight unit,
  /// wireframe 26): `surface` track with a 1 px `border` border, radius 14.
  field,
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
    this.mono = false,
    this.labelStyle,
  });

  final List<Segment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;
  final SegmentedTrack track;
  final double? segmentWidth;
  final double segmentHeight;

  /// Labels in mono 14 (numbers: the Custom field sheet's step, wireframe
  /// 44).
  final bool mono;

  /// The unselected label's style (the first-run Units step: 15/600);
  /// the selected one is bold. Defaults to 14/500 (or mono).
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final expand = segmentWidth == null;
    // Segments drawn under 44 (Week starts on: 40) borrow the track's
    // vertical padding for their hit area, so touch targets stay 44.
    final extraHit = ((AppSize.minTouch - segmentHeight) / 2).clamp(
      0.0,
      AppSpace.xxs,
    );
    final radius = track == SegmentedTrack.tabs
        ? AppRadius.iconButton
        : AppRadius.segment;
    final children = <Widget>[];
    for (var i = 0; i < segments.length; i++) {
      final s = segments[i];
      final button = _SegmentButton(
        label: s.label,
        selected: s.value == selected,
        onTap: onChanged == null ? null : () => onChanged!(s.value),
        width: segmentWidth,
        height: segmentHeight,
        extraHit: extraHit,
        style: labelStyle ?? (mono ? context.text.mono : context.text.chip),
        radius: radius,
      );
      if (i > 0) children.add(const SizedBox(width: AppSpace.xxs));
      children.add(expand ? Expanded(child: button) : button);
    }
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpace.xxs,
        vertical: AppSpace.xxs - extraHit,
      ),
      decoration: BoxDecoration(
        color: switch (track) {
          SegmentedTrack.raised => t.track,
          SegmentedTrack.sunken => t.bg,
          SegmentedTrack.tabs || SegmentedTrack.field => t.surface,
        },
        borderRadius: BorderRadius.circular(
          track == SegmentedTrack.tabs
              ? AppRadius.button
              : AppRadius.segmentTrack,
        ),
        border: track == SegmentedTrack.raised
            ? null
            : Border.all(color: t.border),
      ),
      child: Stack(
        children: [
          // The highlight under the selected segment slides (ANIM-7). The
          // segments are equally wide, so its place follows from the
          // index and the row's width.
          if (segments.indexWhere((s) => s.value == selected) case final i
              when i >= 0)
            Positioned.fill(
              child: _Highlight(
                index: i,
                count: segments.length,
                extraHit: extraHit,
                radius: radius,
              ),
            ),
          Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            children: children,
          ),
        ],
      ),
    );
  }
}

/// The selected segment's `primary` fill, sliding to [index] over
/// `AppMotion.toggle` (none with reduced motion).
class _Highlight extends StatelessWidget {
  const _Highlight({
    required this.index,
    required this.count,
    required this.extraHit,
    required this.radius,
  });

  final int index;
  final int count;
  final double extraHit;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.primary;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = AppSpace.xxs;
        final width = (box.maxWidth - gap * (count - 1)) / count;
        return Stack(
          children: [
            AnimatedPositioned(
              duration: AppMotion.orNone(
                AppMotion.toggle,
                reduced: reducedMotion(context),
              ),
              curve: AppMotion.enter.curve,
              left: index * (width + gap),
              width: width,
              top: extraHit,
              bottom: extraHit,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(radius),
                ),
              ),
            ),
          ],
        );
      },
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
    required this.radius,
    this.extraHit = 0,
    required this.style,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double? width;
  final double height;
  final double radius;

  /// Invisible tap area above and below the visible segment.
  final double extraHit;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(this.radius);
    // One semantics node per segment: label, selected state and tap.
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: extraHit),
            // The fill is the track's sliding highlight.
            child: Material(
              color: Colors.transparent,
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.xxs,
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: AnimatedDefaultTextStyle(
                        duration: AppMotion.orNone(
                          AppMotion.toggle,
                          reduced: reducedMotion(context),
                        ),
                        curve: AppMotion.enter.curve,
                        style: style.copyWith(
                          color: selected ? t.onPrimary : t.text,
                          fontWeight: selected
                              ? FontWeight.w700
                              : style.fontWeight,
                        ),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                      ),
                    ),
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
