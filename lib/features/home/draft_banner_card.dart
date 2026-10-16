import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/home_summary.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/dashed_border.dart';

/// The Home draft banner (wireframe 1, DRAFT-5): a dashed accent card with
/// a pencil box, "Unfinished: {exercise}", "{n} sets · expires in {x}" and
/// a chevron. Tapping opens the Unfinished sheet.
class DraftBannerCard extends StatelessWidget {
  const DraftBannerCard({super.key, required this.banner, required this.onTap});

  final DraftBanner banner;
  final VoidCallback onTap;

  static const _stroke = AppSize.accentOutline;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final radius = BorderRadius.circular(AppRadius.card);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: DashedBorder(
          radius: AppRadius.card,
          strokeWidth: _stroke,
          // `accentText`: the lime as drawn in dark mode; the darker accent
          // in light mode, where lime dashes vanish on white.
          color: t.accentText,
          child: Material(
            color: t.surface,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                // Wireframe padding 12/14 plus the 1.5 dp dashed border.
                padding: const EdgeInsets.symmetric(
                  vertical: 12 + _stroke,
                  horizontal: 14 + _stroke,
                ),
                child: Row(
                  children: [
                    Container(
                      width: AppSize.iconBox,
                      height: AppSize.iconBox,
                      decoration: BoxDecoration(
                        color: t.raised,
                        borderRadius: BorderRadius.circular(
                          AppRadius.iconButton,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: AppIcon(
                        AppIcons.pencil,
                        size: AppSize.iconSmall,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Strings.draftBannerTitle(
                              banner.draft.exercise.name,
                            ),
                            style: text.bannerTitle,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            Strings.draftBannerBody(
                              banner.draft.sets.length,
                              banner.expiresIn,
                              banner.others,
                            ),
                            style: text.hint,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    AppIcon(AppIcons.chevronRight, size: 20, color: t.text),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
