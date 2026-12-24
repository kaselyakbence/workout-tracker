import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';
import 'icon_square_button.dart';

/// The "Last 42.1" line under a measurement's value (boards 187, 188,
/// BODY-12). With [onUse] (the card is at "–") it is a button in the theme's
/// colour; without it, muted text. An empty [text] only keeps the height, so
/// the buttons of two cards in a row line up.
typedef StepperLast = ({
  String text,
  String semanticLabel,
  VoidCallback? onUse,
});

/// A stepper card (wireframes 7, 12): label, large mono value that can be
/// tapped to type, and minus/plus buttons (48 high, `border2` outline).
class StepperCard extends StatelessWidget {
  const StepperCard({
    super.key,
    required this.label,
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
    required this.onTapValue,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.valueSemanticLabel,
    this.dimmed = false,
    this.valueSize = 44,
    this.valuePadding = const EdgeInsets.fromLTRB(0, 8, 0, 12),
    this.headerTrailing,
    this.warned = false,
    this.subline,
    this.valueColor,
    this.stepsFaded = false,
    this.last,
    this.removeLabel,
    this.onRemove,
    this.shortenLabel = false,
    this.fadeOffStep = false,
  });

  final String label;
  final String value;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final VoidCallback onTapValue;
  final String decreaseLabel;
  final String increaseLabel;
  final String valueSemanticLabel;

  /// Shows the value in `border2` (wireframe 18: a fresh 0).
  final bool dimmed;
  final double valueSize;

  /// Space around the value: 8/12 (wireframe 7); 6/10 on the cardio
  /// field cards (wireframe 29).
  final EdgeInsets valuePadding;

  /// A control at the right of the label (the Weight card's `kg | lb`
  /// switch, wireframe 7). Its 44-high row starts at the card's inner top
  /// (markup: margin -14 0) and reaches 10 into the right padding (markup:
  /// -8, with 40-wide targets; ours are 44, so the right pill keeps its
  /// place). The label and value sit where they do without it.
  final Widget? headerTrailing;

  /// An unusual value (WARN-2): a 2 dp `warning` outline (the padding drops
  /// by 1, so the card keeps its size) and the value in `warning`.
  final bool warned;

  /// The value's colour instead of `text` (the Time card while a hold
  /// runs: the mark colour, board 135). [warned] and [dimmed] win.
  final Color? valueColor;

  /// The −/+ buttons drawn at 35 % and inert (board 135: a hold runs).
  final bool stepsFaded;

  /// A line under the value (the Time card, boards 133, 136: 16 high,
  /// centred, 12 above the buttons; "No target" for 0:00, else empty). The
  /// value then has no space below it.
  final String? subline;

  /// The "Last" line, 6 under the value's digits and 10 above the buttons
  /// (boards 187, 188). Not together with [subline].
  final StepperLast? last;

  /// The × in the card's top right corner (BODY-9), named [removeLabel].
  final VoidCallback? onRemove;
  final String? removeLabel;

  /// Cuts a label that is too long with an ellipsis (a custom name) instead
  /// of drawing it smaller. Only with [onRemove].
  final bool shortenLabel;

  /// Draws a −/+ that is off at 35 % (board 192) instead of in `muted`.
  final bool fadeOffStep;

  Widget _faded(Widget steps) => stepsFaded
      ? Opacity(
          opacity: 0.35,
          child: IgnorePointer(child: ExcludeSemantics(child: steps)),
        )
      : steps;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final trailing = headerTrailing;
    final last = this.last;
    final padding = last != null
        ? valuePadding.copyWith(bottom: valuePadding.bottom - 6)
        : subline != null
        ? valuePadding.copyWith(bottom: 0)
        : valuePadding;
    final valueArea = Semantics(
      button: true,
      label: valueSemanticLabel,
      onTap: onTapValue,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTapValue,
        borderRadius: BorderRadius.circular(AppRadius.iconButton),
        child: Padding(
          padding: padding,
          child: _FittedLine(
            value,
            style: text.stepperValue.copyWith(
              fontSize: valueSize,
              color: warned
                  ? t.warning
                  : dimmed
                  ? t.border2
                  : valueColor ?? t.text,
            ),
          ),
        ),
      ),
    );
    final labelText = Text(
      label,
      maxLines: onRemove == null ? null : 1,
      overflow: shortenLabel ? TextOverflow.ellipsis : null,
      style: text.fieldLabel,
    );
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onRemove != null)
          Padding(
            // Up to the × (16 wide, 16 from the card's edge), 2 before it.
            padding: const EdgeInsets.only(right: 20),
            child: shortenLabel
                ? labelText
                : _FittedLine(
                    label,
                    style: text.fieldLabel,
                    alignment: Alignment.centerLeft,
                  ),
          )
        else if (trailing == null)
          labelText
        else
          Padding(
            // Clear of the control's first pill (its target starts 78 from
            // the content's right edge; the pill about 6 further in). At
            // 360 dp and 1.3x text the label shrinks rather than clipping.
            padding: const EdgeInsets.only(right: 72),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(label, maxLines: 1, style: text.fieldLabel),
            ),
          ),
        if (last == null) valueArea else _LastLine(last, value: valueArea),
        if (subline case final line?)
          Padding(
            padding: EdgeInsets.only(bottom: valuePadding.bottom),
            child: SizedBox(
              height: AppSize.stepperSubline,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(line, maxLines: 1, style: text.fieldLabel),
                ),
              ),
            ),
          ),
        _faded(
          Row(
            children: [
              Expanded(
                child: _StepButton(
                  icon: AppIcons.minus,
                  label: decreaseLabel,
                  onPressed: onDecrease,
                  fadeOff: fadeOffStep,
                  rowFaded: stepsFaded,
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              Expanded(
                child: _StepButton(
                  icon: AppIcons.plus,
                  label: increaseLabel,
                  onPressed: onIncrease,
                  fadeOff: fadeOffStep,
                  rowFaded: stepsFaded,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: warned
            ? Border.all(color: t.warning, width: AppSize.warnedField)
            : Border.all(color: t.border),
      ),
      child: Stack(
        children: [
          Padding(padding: EdgeInsets.all(warned ? 13 : 14), child: column),
          if (trailing != null)
            Positioned(
              top: 0,
              right: 4,
              child: SizedBox(height: AppSize.minTouch, child: trailing),
            ),
          if (onRemove case final remove?)
            Positioned(
              top: 0,
              right: 2,
              child: IconSquareButton(
                icon: AppIcons.close,
                iconSize: 16,
                strokeWidth: 2,
                color: t.muted,
                semanticLabel: removeLabel!,
                onPressed: remove,
              ),
            ),
        ],
      ),
    );
  }
}

/// One line of text, drawn smaller when it is too wide. It keeps the height
/// of the full-size line, so the buttons of two cards in a row stay level.
class _FittedLine extends StatelessWidget {
  const _FittedLine(
    this.text, {
    required this.style,
    this.alignment = Alignment.center,
  });

  final String text;
  final TextStyle style;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: alignment,
    children: [
      // A space, not an empty text: that one's height rounds differently.
      ExcludeSemantics(child: Text(' ', style: style)),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, maxLines: 1, style: style),
      ),
    ],
  );
}

/// [value] with the "Last" line below it (see [StepperCard.last]). The line
/// is 16 high, but its button takes 44: the gap to the −/+ buttons and the
/// space under the digits belong to it.
class _LastLine extends StatelessWidget {
  const _LastLine(this.last, {required this.value});

  final StepperLast last;
  final Widget value;

  static const _gap = AppSpace.sm;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final onUse = last.onUse;
    // Grows with the text size instead of clipping or shrinking the text.
    final line = MediaQuery.textScalerOf(context).scale(AppSize.stepperSubline);
    final style = context.text.fieldLabel;
    final shown = Padding(
      padding: const EdgeInsets.only(bottom: _gap),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          height: line,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              last.text,
              maxLines: 1,
              style: onUse == null
                  ? style.copyWith(fontWeight: FontWeight.w400)
                  : style.copyWith(color: t.primaryText),
            ),
          ),
        ),
      ),
    );
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            value,
            SizedBox(height: line + _gap),
          ],
        ),
        if (last.text.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: onUse == null ? line + _gap : AppSize.minTouch,
            child: onUse == null
                ? shown
                : Semantics(
                    container: true,
                    button: true,
                    label: last.semanticLabel,
                    onTap: onUse,
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: onUse,
                      borderRadius: BorderRadius.circular(AppRadius.iconButton),
                      child: shown,
                    ),
                  ),
          ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.fadeOff = false,
    this.rowFaded = false,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// See [StepperCard.fadeOffStep].
  final bool fadeOff;

  /// The card fades both buttons itself ([StepperCard.stepsFaded]): in
  /// `muted` as well they would be fainter than drawn (board 183).
  final bool rowFaded;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.iconButton),
      side: BorderSide(color: t.border2),
    );
    final faded = fadeOff && onPressed == null;
    final button = Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onPressed,
          child: SizedBox(
            height: 48,
            child: Center(
              child: AppIcon(
                icon,
                size: 20,
                strokeWidth: 2.2,
                color: onPressed == null && !faded && !rowFaded
                    ? t.muted
                    : t.text,
              ),
            ),
          ),
        ),
      ),
    );
    return faded ? Opacity(opacity: 0.35, child: button) : button;
  }
}
