import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/settings/appearance.dart';
import 'app_icon.dart';

/// The four theme cards (THEME-1, THEME-7, THEME-14, board 87), 10 apart. Shared by
/// Settings and the first-run "Pick your look" step (RUN-9).
class ThemeChoiceList extends StatelessWidget {
  const ThemeChoiceList({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final ThemeId selected;
  final ValueChanged<ThemeId> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final id in ThemeId.values) ...[
          if (id != ThemeId.values.first) const SizedBox(height: AppSpace.xs),
          ThemeCard(
            theme: id,
            selected: id == selected,
            onTap: () => onChanged(id),
          ),
        ],
      ],
    );
  }
}

/// One theme card (board 87): the swatch (light and dark half), the name
/// with DEFAULT on Cobalt, the tagline, and a round radio. `surface` card
/// with a 1 px `border`; selected, a 1.5 `primary` outline.
class ThemeCard extends StatelessWidget {
  const ThemeCard({
    super.key,
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  final ThemeId theme;
  final bool selected;
  final VoidCallback onTap;

  static const _gap = 14.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final radius = BorderRadius.circular(AppRadius.settingsCard);
    return Semantics(
      label: Strings.themeCardLabel(theme),
      checked: selected,
      inMutuallyExclusiveGroup: true,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: t.surface,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: _gap, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? t.mark : t.border,
                width: selected ? AppSize.accentOutline : AppSize.border,
              ),
            ),
            child: Row(
              children: [
                _Swatch(theme: theme),
                const SizedBox(width: _gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpace.xs,
                        children: [
                          Text(
                            Strings.themeName(theme),
                            style: text.entryTitle,
                          ),
                          if (theme == ThemeId.defaultValue)
                            const _DefaultTag(),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(Strings.themeTagline(theme), style: text.secondary),
                    ],
                  ),
                ),
                const SizedBox(width: _gap),
                _Radio(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DefaultTag extends StatelessWidget {
  const _DefaultTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.soonTag),
        border: Border.all(color: context.tokens.border2),
      ),
      child: Text(
        Strings.themeDefaultTag.toUpperCase(),
        style: context.text.themeTag,
      ),
    );
  }
}

/// 68 × 50, radius 12, a neutral 1 px frame: the theme's light palette on
/// the left, its dark palette on the right, each with two `primary` bars.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.theme});

  final ThemeId theme;

  @override
  Widget build(BuildContext context) {
    Widget half(AppTokens p) => Expanded(
      child: ColoredBox(
        color: p.bg,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _bar(
                p.primaryText,
                0.7,
                AppSize.themeSwatchBar,
                AppRadius.themeSwatchBar,
              ),
              const SizedBox(height: 5),
              _bar(
                p.primaryText.withValues(alpha: 0.35),
                0.9,
                AppSize.themeSwatchBarThin,
                AppRadius.themeSwatchBarThin,
              ),
            ],
          ),
        ),
      ),
    );
    return Container(
      width: AppSize.themeSwatchWidth,
      height: AppSize.themeSwatchHeight,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.themeSwatch),
        border: Border.all(color: ThemeSwatchColors.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          half(AppTokens.of(theme, dark: false)),
          half(AppTokens.of(theme, dark: true)),
        ],
      ),
    );
  }

  static Widget _bar(Color color, double width, double height, double r) =>
      FractionallySizedBox(
        widthFactor: width,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(r),
          ),
        ),
      );
}

/// 24 dp: selected, a `primary` disc with a 14 dp tick in `onPrimary`;
/// otherwise a 2 dp `border2` ring.
class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: AppSize.themeRadio,
      height: AppSize.themeRadio,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? t.primary : null,
        border: selected ? null : Border.all(color: t.border2, width: 2),
      ),
      child: selected
          ? AppIcon(
              AppIcons.tick,
              size: AppSize.checkboxTick,
              color: t.onPrimary,
            )
          : null,
    );
  }
}

/// The compact picker's row (THEME-13, boards 100, 101): one tile per
/// theme, sharing the width, 8 apart. Settings only; the first-run step
/// keeps [ThemeChoiceList] (RUN-10).
class ThemeTileRow extends StatelessWidget {
  const ThemeTileRow({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final ThemeId selected;
  final ValueChanged<ThemeId> onChanged;

  @override
  Widget build(BuildContext context) {
    // CSS stretches the row's items to the tallest (the selected tile's
    // 2 dp ring), so every tile is as tall as that one.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final id in ThemeId.values) ...[
            if (id != ThemeId.values.first) const SizedBox(width: AppSpace.xs),
            Expanded(
              child: ThemeTile(
                theme: id,
                selected: id == selected,
                onTap: () => onChanged(id),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One tile (board 100): radius 14, padding 6 6 8 6, a 1 dp `border`
/// outline (selected: a 2 dp `primaryText` ring and an 18 dp `primary`
/// check badge 4 dp inside the top right corner), the 44 dp swatch (radius
/// 9, the light half then the dark half) and the name 6 below at 12 sp.
class ThemeTile extends StatelessWidget {
  const ThemeTile({
    super.key,
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  final ThemeId theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final radius = BorderRadius.circular(AppRadius.themeTile);
    return Semantics(
      label: Strings.themeCardLabel(theme),
      checked: selected,
      inMutuallyExclusiveGroup: true,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? t.primaryText : t.border,
                width: selected ? AppSize.themeTileRing : AppSize.border,
              ),
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TileSwatch(theme: theme),
                      const SizedBox(height: 6),
                      Text(
                        Strings.themeName(theme),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: selected ? text.badge : text.themeTileName,
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Positioned(
                    top: AppSpace.xxs,
                    right: AppSpace.xxs,
                    child: Container(
                      width: AppSize.themeTileBadge,
                      height: AppSize.themeTileBadge,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: t.primary,
                      ),
                      child: AppIcon(
                        AppIcons.tick,
                        size: AppSize.themeTileTick,
                        strokeWidth: 3.4,
                        color: t.onPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 44 dp tall, radius 9, the neutral 1 px frame: the light palette's
/// `bg` and `primary` bars on the left, the dark one's on the right.
class _TileSwatch extends StatelessWidget {
  const _TileSwatch({required this.theme});

  final ThemeId theme;

  @override
  Widget build(BuildContext context) {
    Widget half(AppTokens p) => Expanded(
      child: ColoredBox(
        color: p.bg,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Swatch._bar(
                p.primaryText,
                0.7,
                AppSize.themeTileBar,
                AppRadius.themeTileBar,
              ),
              const SizedBox(height: 5),
              _Swatch._bar(
                p.primaryText.withValues(alpha: 0.35),
                0.9,
                AppSize.themeTileBarThin,
                AppRadius.themeTileBarThin,
              ),
            ],
          ),
        ),
      ),
    );
    return Container(
      height: AppSize.themeTileSwatchHeight,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.themeTileSwatch),
        border: Border.all(color: ThemeSwatchColors.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          half(AppTokens.of(theme, dark: false)),
          half(AppTokens.of(theme, dark: true)),
        ],
      ),
    );
  }
}
