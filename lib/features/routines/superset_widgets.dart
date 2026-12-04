import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../shared/widgets/app_icon.dart';

/// Where a row sits in a superset's outline (SSET-2, SSET-3): alone, or
/// the first, a middle or the last member of a group.
enum SupersetPiece {
  single,
  first,
  middle,
  last;

  bool get grouped => this != single;
}

/// Paints one member's part of a group's joined outline (boards 164, 165):
/// the fill and the 1.5 dp outline of one rounded rectangle around the
/// whole group, cut to this row. A row of a group is laid out on its own
/// (it can be dragged), so each paints its slice.
class SupersetFramePainter extends CustomPainter {
  const SupersetFramePainter({
    required this.piece,
    required this.fill,
    required this.outline,
    this.width = AppSize.accentOutline,
    this.radius = AppRadius.card,
  });

  final SupersetPiece piece;
  final Color fill;
  final Color outline;
  final double width;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    // The rectangle runs past the row on the open sides, then is cut back.
    final reach = radius + width;
    final top = piece == SupersetPiece.first || piece == SupersetPiece.single
        ? 0.0
        : -reach;
    final bottom = piece == SupersetPiece.last || piece == SupersetPiece.single
        ? size.height
        : size.height + reach;
    final half = width / 2;
    final rect = Rect.fromLTRB(
      half,
      top + half,
      size.width - half,
      bottom - half,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius - half));
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRRect(rrect.inflate(half), Paint()..color = fill)
      ..drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = outline,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(SupersetFramePainter old) =>
      old.piece != piece ||
      old.fill != fill ||
      old.outline != outline ||
      old.width != width ||
      old.radius != radius;
}

/// The link between two neighbours in Edit routine (SSET-2, boards 164,
/// 169). Unlinked: a quiet 14 dp glyph on a 28 dp disc in the page colour
/// (`border2`, weaker than any text). Linked: a filled 36 dp disc in
/// `primary` with a 3 dp ring in the page colour. The caller places it;
/// its tap area is 44 dp.
class SupersetLinkButton extends StatelessWidget {
  const SupersetLinkButton({
    super.key,
    required this.linked,
    required this.enabled,
    required this.semanticLabel,
    required this.onPressed,
  });

  final bool linked;

  /// False when the group would grow past 4 (SSET-2); unlinking always
  /// works.
  final bool enabled;
  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return linked
        ? Container(
            width: AppSize.linkFilled,
            height: AppSize.linkFilled,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: t.primary,
              border: Border.all(color: t.bg, width: AppSize.linkRing),
            ),
            alignment: Alignment.center,
            child: AppIcon(
              AppIcons.link,
              size: AppSize.linkFilledGlyph,
              strokeWidth: 2.4,
              color: t.onPrimary,
            ),
          )
        : Container(
            width: AppSize.linkQuiet,
            height: AppSize.linkQuiet,
            decoration: BoxDecoration(shape: BoxShape.circle, color: t.bg),
            alignment: Alignment.center,
            child: Opacity(
              // A disabled link (a fifth member) is fainter still.
              opacity: enabled ? 1 : 0.4,
              child: AppIcon(
                AppIcons.link,
                size: AppSize.linkQuietGlyph,
                strokeWidth: 2,
                color: t.border2,
              ),
            ),
          );
  }
}

/// The 44 dp tap target of a [SupersetLinkButton]: transparent, labelled
/// for TalkBack, inert when disabled.
class SupersetLinkTarget extends StatelessWidget {
  const SupersetLinkTarget({
    super.key,
    required this.button,
    this.semantics = true,
  });

  final SupersetLinkButton button;

  /// The filled link's upper half has a second, unlabelled target in the
  /// item above (see `EditRoutineScreen`).
  final bool semantics;

  @override
  Widget build(BuildContext context) {
    final onTap = button.enabled ? button.onPressed : null;
    final target = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: const SizedBox(width: AppSize.minTouch, height: AppSize.minTouch),
    );
    if (!semantics) return ExcludeSemantics(child: target);
    return Semantics(
      container: true,
      button: true,
      enabled: button.enabled,
      label: button.semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: target,
    );
  }
}

/// "Superset with Pull-Up" on a History card (SSET-8, board 168): a 22 dp
/// pill with a 1 dp `border2` outline, the 11 dp link and 11/600 muted.
class SupersetTag extends StatelessWidget {
  const SupersetTag({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: AppSize.supersetTag,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSize.supersetTag / 2),
        border: Border.all(color: t.border2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(AppIcons.link, size: 11, strokeWidth: 2.4, color: t.muted),
          const SizedBox(width: AppSpace.xxs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.tag,
            ),
          ),
        ],
      ),
    );
  }
}
