import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// Opens a wireframe-style bottom sheet: `surface`, 1 px `line` top
/// border, radius 24 top, 40×4 drag handle, title (22/w700) and [child].
///
/// The sheet rises with the keyboard and scrolls when it does not fit.
/// (React analogy: a portal-rendered modal that resolves a promise.)
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  double titleGap = 20,
  double handleGap = 18,
  String? eyebrow,
  bool largeTitle = false,
  double bottomGap = 28,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => AppBottomSheet(
      title: title,
      titleGap: titleGap,
      handleGap: handleGap,
      eyebrow: eyebrow,
      largeTitle: largeTitle,
      bottomGap: bottomGap,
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
    this.bottomGap = 28,
  });

  final String title;
  final Widget child;
  final double titleGap;

  /// Space under the drag handle (16 in New exercise, sprint 2).
  final double handleGap;

  /// Optional uppercase label above the title, 6 above it (wireframe 14
  /// "UNFINISHED EXERCISE").
  final String? eyebrow;

  /// 24/w700 title (wireframe 14) instead of 22.
  final bool largeTitle;

  /// Space under the content, above the system inset (24 in the category
  /// filter sheet, wireframe 49).
  final double bottomGap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          border: Border(top: BorderSide(color: t.line)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpace.screen,
            14 + AppSize.border, // below the top border
            AppSpace.screen,
            bottomGap + media.padding.bottom,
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
                    color: t.lineStrong,
                    borderRadius: BorderRadius.circular(AppRadius.handle),
                  ),
                ),
              ),
              SizedBox(height: handleGap),
              if (eyebrow != null) ...[
                Text(eyebrow!, style: context.text.sectionLabel),
                const SizedBox(height: 6),
              ],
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
              child,
            ],
          ),
        ),
      ),
    );
  }
}
