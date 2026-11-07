import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/ads/banner_slot.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// Opens a wireframe-style bottom sheet: `surface`, 1 px `border` top
/// border, radius 24 top, 40×4 drag handle, title (22/w700) and [child].
/// Without a [title] the content follows the handle (the streak sheet,
/// wireframe 40); [semanticLabel] then names the sheet.
///
/// The sheet rises with the keyboard and scrolls when it does not fit.
/// (React analogy: a portal-rendered modal that resolves a promise.)
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required String? title,
  required WidgetBuilder builder,
  double titleGap = 20,
  double handleGap = 18,
  String? eyebrow,
  bool largeTitle = false,
  double topGap = 14,
  double bottomGap = 28,
  String? semanticLabel,
  AnimationStyle? animationStyle,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: animationStyle,
    builder: (context) => AppBottomSheet(
      title: title,
      titleGap: titleGap,
      handleGap: handleGap,
      eyebrow: eyebrow,
      largeTitle: largeTitle,
      topGap: topGap,
      bottomGap: bottomGap,
      semanticLabel: semanticLabel,
      child: builder(context),
    ),
  );
}

class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    required this.title,
    required this.child,
    this.titleGap = 20,
    this.handleGap = 18,
    this.eyebrow,
    this.largeTitle = false,
    this.topGap = 14,
    this.bottomGap = 28,
    this.semanticLabel,
  });

  final String? title;
  final Widget child;
  final double titleGap;

  /// Space under the drag handle (16 in New exercise, sprint 2).
  final double handleGap;

  /// Optional uppercase label above the title, 6 above it (wireframe 14
  /// "UNFINISHED EXERCISE").
  final String? eyebrow;

  /// 24/w700 title (wireframe 14) instead of 22.
  final bool largeTitle;

  /// Space above the drag handle, inside the top border (10 in the streak
  /// sheet, wireframe 40).
  final double topGap;

  /// Space under the content, above the system inset (24 in the category
  /// filter sheet, wireframe 49).
  final double bottomGap;

  /// Names an untitled sheet for TalkBack.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final media = MediaQuery.of(context);
    Widget sheet = Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          border: Border(top: BorderSide(color: t.border)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpace.screen,
            topGap + AppSize.border, // below the top border
            AppSpace.screen,
            // ADS-19: at least 24 dp above the ad while the banner shows
            // (the sheet ends right on it).
            (BannerSlotScope.shownOf(context)
                    ? math.max(bottomGap, AppSpace.xxl)
                    : bottomGap) +
                media.padding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: t.border2,
                    borderRadius: BorderRadius.circular(AppRadius.handle),
                  ),
                ),
              ),
              SizedBox(height: handleGap),
              if (eyebrow != null) ...[
                Text(eyebrow!, style: context.text.sectionLabel),
                const SizedBox(height: 6),
              ],
              if (title case final title?) ...[
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: largeTitle
                        ? context.text.sheetTitleLarge
                        : context.text.detailTitle.copyWith(letterSpacing: 0),
                  ),
                ),
                SizedBox(height: titleGap),
              ],
              child,
            ],
          ),
        ),
      ),
    );
    if (semanticLabel case final label?) {
      sheet = Semantics(
        namesRoute: true,
        scopesRoute: true,
        explicitChildNodes: true,
        label: label,
        child: sheet,
      );
    }
    return sheet;
  }
}
